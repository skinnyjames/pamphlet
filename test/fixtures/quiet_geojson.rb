class Pamphlet::QuietGeoJSON < Pamphlet::GeoJSONLayer
  class << self
    attr_accessor :points, :lines
  end

  def render(canvas, &block)
    self.class.points = []
    self.class.lines = []
    super
  end

  def draw_point(tp, props)
    pos = tile_bounds.tile_point_to_screen(tp, zoom)
    self.class.points << [pos.x.round, pos.y.round]
    super
  end

  def flush_run(run, color, width)
    self.class.lines << { run: run.map { |x, y| [x.round, y.round] }, color: color, width: width } if run.size > 1
    super
  end
end