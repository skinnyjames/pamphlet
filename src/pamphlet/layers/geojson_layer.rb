module Pamphlet
  class GeoJSONLayer < Hokusai::Block
    template <<~EOF
    [template]
      virtual
    EOF

    class PointEvent
      attr_reader :layer, :pos, :props, :stopped

      def initialize(layer, pos, props)
        @layer = layer
        @pos = pos
        @props = props
        @stopped = false
      end

      # Public: skip the layer's own circle for this point
      def stop
        @stopped = true
      end
    end

    computed :data, default: nil
    computed :line_color, default: [44, 68, 224], convert: Hokusai::Color
    computed :line_width, default: 6.0, convert: proc(&:to_f)
    computed :point_radius, default: 6.0, convert: proc(&:to_f)

    inject :map_control

    def tile_bounds
      map_control.bounds
    end

    def zoom
      map_control.zoom
    end

    def initialize(**args)
      super

      node.meta.set_prop(:z, "2")
      node.meta.set_prop(:ztarget, "parent")
    end

    def projected
      unless data.equal?(@projected_data) && zoom == @projected_zoom
        crs = tile_bounds.crs
        @projected = features(data).map do |props, geom|
          [geom["type"], project_coords(geom["type"], geom["coordinates"], crs), props || {}]
        end
        @projected_data = data
        @projected_zoom = zoom
      end

      @projected
    end

    def render(canvas)
      return yield(canvas) if data.nil? || tile_bounds.nil?
      sb = tile_bounds.screen_bounds
      pad = line_width * 2
      bounds = [sb.min.x - pad, sb.min.y - pad, sb.max.x + pad, sb.max.y + pad]

      draw do
        projected.each do |type, coords, props|
          case type
          when "LineString"
            draw_line(coords, props, bounds)
          when "MultiLineString", "Polygon"
            coords.each { |ring| draw_line(ring, props, bounds) }
          when "MultiPolygon"
            coords.each { |rings| rings.each { |ring| draw_line(ring, props, bounds) } }
          end
        end

        projected.each do |type, coords, props|
          case type
          when "Point"
            draw_point(coords, props)
          when "MultiPoint"
            coords.each { |p| draw_point(p, props) }
          end
        end
      end

      yield canvas
    end

    private

    def draw_point(tp, props)
      s = tile_bounds.tile_point_to_screen(tp, zoom)

      event = PointEvent.new(self, s, props)
      emit("point", event)
      return if event.stopped

      circle(s.x, s.y, (props["marker-radius"] || point_radius).to_f) do |c|
        c.color = color_for(props["marker-color"], line_color)
      end
    end

    def draw_line(tps, props, bounds)
      color = color_for(props["stroke"], line_color)
      width = (props["stroke-width"] || line_width).to_f
      min_x, min_y, max_x, max_y = bounds

      run = []
      prev = nil

      tps.each do |tp|
        s = tile_bounds.tile_point_to_screen(tp, zoom)

        if prev
          off = (prev.x < min_x && s.x < min_x) || (prev.x > max_x && s.x > max_x) ||
                (prev.y < min_y && s.y < min_y) || (prev.y > max_y && s.y > max_y)

          if off
            flush_run(run, color, width)
            run = []
          else
            run << [prev.x, prev.y] if run.empty?
            run << [s.x, s.y]
          end
        end

        prev = s
      end

      flush_run(run, color, width)
    end

    def flush_run(run, color, width)
      return if run.size < 2

      polyline(run) do |c|
        c.type = :linear
        c.width = width
        c.color = color
      end
    end

    def color_for(value, fallback)
      case value
      when Array
        value
      when String
        hex = value.sub("#", "")
        [hex[0, 2].to_i(16), hex[2, 2].to_i(16), hex[4, 2].to_i(16)]
      else
        fallback
      end
    end

    def features(obj, props = nil)
      case obj["type"]
      when "FeatureCollection"
        obj["features"].flat_map { |f| features(f) }
      when "Feature"
        obj["geometry"] ? features(obj["geometry"], obj["properties"]) : []
      when "GeometryCollection"
        obj["geometries"].flat_map { |g| features(g, props) }
      else
        [[props, obj]]
      end
    end

    def project_coords(type, coords, crs)
      case type
      when "Point"
        project(coords, crs)
      when "MultiPoint", "LineString"
        coords.map { |c| project(c, crs) }
      when "MultiLineString", "Polygon"
        coords.map { |line| line.map { |c| project(c, crs) } }
      when "MultiPolygon"
        coords.map { |rings| rings.map { |ring| ring.map { |c| project(c, crs) } } }
      else
        []
      end
    end

    def project(pos, crs)
      crs.lat_lng_to_point(Pamphlet::LatLng.new(pos[1], pos[0]), zoom)
    end
  end
end
