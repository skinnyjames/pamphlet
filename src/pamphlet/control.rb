module Pamphlet
  class Control
    attr_accessor :center_changed, :dragging, :bounds, :bounds_size,
                  :min_zoom, :max_zoom
    attr_reader :center, :zoom, :crs

    def initialize(center, zoom: 13, min_zoom: 0, max_zoom: 19, crs: EPSG3857)
      @center = center
      @center_changed = false
      @crs = crs
      @min_zoom = min_zoom
      @max_zoom = max_zoom
      @bounds = nil
      @bounds_size = nil
      @dragging = false
      self.zoom = zoom
    end

    def center=(value)
      @center = value
      update_bounds! if bounds_size
    end

    def zoom=(value)
      @zoom = [[value, min_zoom].max, max_zoom].min
    end

    def zoom_in = self.zoom += 1
    def zoom_out = self.zoom -= 1

    def center_point = crs.lat_lng_to_point(center, zoom)

    def resize(canvas)
      @bounds_size = Bounds.new([canvas.x, canvas.y], [canvas.x + canvas.width, canvas.y + canvas.height])
      update_bounds!
    end

    def zoom_around(pos, value)
      before = zoom
      self.zoom = value
      return if zoom == before || bounds_size.nil?

      middle = bounds_size.center
      dx = (pos.x - middle.x) / TileBounds::TILE_SIZE
      dy = (pos.y - middle.y) / TileBounds::TILE_SIZE

      old = crs.lat_lng_to_point(center, before)
      scale = 2.0 ** (zoom - before)

      self.center = crs.point_to_lat_lng(
        Point.new((old.x + dx) * scale - dx, (old.y + dy) * scale - dy),
        zoom
      )
    end

    def update_bounds!
      @bounds = TileBounds.new(crs, center, bounds_size)
    end
  end
end
