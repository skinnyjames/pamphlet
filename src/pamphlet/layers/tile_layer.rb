module Pamphlet
  class TileLayer < Hokusai::Block
    MAX_DOWNLOADS = 6
    RETRY_AFTER = 15.0
    
    template <<~EOF
    [template]
      empty {
        @wheel="wheel"
        @mousedown="mousedown"
        @mousemove="mousemove"
        @tapdown="touch"
        @pinchin="pinch"
        @pinchout="pinch"
      }
    EOF

    uses(
      empty: Hokusai::Blocks::Empty
    )

    computed! :url
    computed :headers, default: {}
    computed :downloads_path, default: "./tile-downloads"
    computed :tile_size, default: 256, convert: proc(&:to_i)
    computed :min_zoom, default: 0, convert: proc(&:to_i)
    computed :max_zoom, default: 18, convert: proc(&:to_i)
    computed :subdomains, default: ['a', 'b', 'c']
    computed :error_tile_url, default: ''
    computed :zoom_offset, default: 0, convert: proc(&:to_i)

    computed :tms, default: false
    computed :zoom_reverse, default: false
    computed :detect_retina, default: false
    computed :cross_origin, default: false
    computed :referrer_policy, default: false

    inject :map_control

    attr_reader :tiles, :levels, :size, :update_interval, :dragging

    def initialize(**args)
      super

      @pending = {}
      @failed = {}
      @tiles = {}
      @dragging = false
      @drag_start = nil
    end

    def wheel(event)
      @wheel = (@wheel || 0.0) + event.scroll
      event.stop
      return if @wheel.abs < 1.0

      map_control.zoom_around(event.pos, zoom + (@wheel > 0 ? 1 : -1))
      @wheel = 0.0
    end

    def mousedown(event)
      drag(event) if event.left.clicked && !@drag_start
    end

    def mousemove(event)
      return unless @drag_start

      event.left.down ? drag(event) : end_drag
    end

    def touch(event)
      @finger = event.input.touch
      return if lifted?
      return end_drag if @finger.count > 1
      return if @spread # one finger left over from a pinch

      drag(event)
    end

    def pinch(event)
      @finger = event.input.touch

      # finger two, measured from finger one, as a fraction of the window's width
      width = map_control.bounds_size.size.x
      dx = event.pinch.pos.x * width
      dy = event.pinch.pos.y * width
      spread = Math.sqrt(dx ** 2 + dy ** 2)
      return if spread.zero?

      @spread ||= spread
      ratio = spread / @spread
      return if ratio < 1.4 && ratio > 0.7

      # one zoom level is twice the distance
      middle = Point.new(event.pos.x + dx / 2.0, event.pos.y + dy / 2.0)
      map_control.zoom_around(middle, zoom + (ratio > 1 ? 1 : -1))
      @spread *= ratio > 1 ? 2.0 : 0.5
    end

    def lifted?
      return true if @finger.count.zero?

      [:none, :released, :swipe_left, :swipe_right, :swipe_up, :swipe_down].include?(@finger.type)
    end

    def finish_touch
      return if @finger.nil? || !lifted?

      end_drag
      @finger = nil
      @spread = nil
    end

    def drag(event)
      return if tile_bounds.nil?

      pos = Point.new(event.pos.x, event.pos.y)

      unless @drag_start
        @drag_start = pos
        map_control.dragging = true
      end

      tile_bounds.drag_offset = pos - @drag_start
    end

    def end_drag(*)
      return unless @drag_start

      off = tile_bounds.drag_offset
      moved = off.x.abs > 5 || off.y.abs > 5
      center = tile_bounds.coords_at(tile_bounds.screen_bounds.center, zoom) if moved

      tile_bounds.drag_offset = Point.new(0, 0)
      @drag_start = nil
      map_control.dragging = false

      if moved
        map_control.center = center
        emit("update", center)
      end
    end

    def on_mounted
      Dir.mkdir(downloads_path) unless Dir.exist?(downloads_path)
    end

    # state now lives on map_control
    def tile_bounds
      map_control.bounds
    end

    def zoom
      map_control.zoom
    end

    def fetch_download(url)
      return @tiles[url] if @tiles[url]

      path = "#{downloads_path}/#{url.gsub(":", "").gsub("/", "_")}"
      return @tiles[url] = Hokusai::Image.from_file(path) if File.exist?(path)

      request_tile(url, path)
      nil
    end

    def request_tile(url, path)
      now = Hokusai.monotonic
      @pending.delete_if { |_, started| now - started > RETRY_AFTER }
      return if @pending[url] || @pending.size >= MAX_DOWNLOADS
      return if @failed[url] && now - @failed[url] < RETRY_AFTER

      @pending[url] = now

      fetch(url, { method: "GET", headers: headers }) do |res|
        @pending.delete(url)

        if res.code == 200
          File.open(path, "wb") do |io|
            res.body.on_read { |content| io << content }
          end
        else
          @failed[url] = Hokusai.monotonic
        end
      end
    end

    def subdomain(coords)
      index = ((coords.x + coords.y) % subdomains.size).abs
      subdomains[index]
    end

    def zoom_for_url
      if zoom_reverse
        max_zoom - zoom
      else
        zoom + zoom_offset
      end
    end

    # https://{s}.somedomain.com/blabla/{z}/{x}/{y}{r}.png'
    def tile_url(coords)
      opts = {
        s: subdomain(coords),
        z: zoom_for_url,
        x: coords.x.to_i,
        y: coords.y.to_i,
        r: ''
      }

      url.gsub(/\{ *([\w_ -]+) *\}/) do |match|
        opts[match[1].to_sym].to_s
      end
    end

    def render(canvas)
      finish_touch

      return yield(canvas) if tile_bounds.nil?

      collection = tile_bounds.collection(zoom)
      offx = collection.offset.x
      offy = collection.offset.y

      draw do
        collection.each do |item|
          x = item.screen.center.x - offx.to_f
          y = item.screen.center.y - offy.to_f
          next if x > canvas.x + canvas.width || x + tile_size < canvas.x
          next if y > canvas.y + canvas.height || y + tile_size < canvas.y

          if file = fetch_download(tile_url(item.map.center))
            image(file, x, y, tile_size.to_f, tile_size.to_f) {}
          end
        end
      end

      yield canvas
    end
  end
end