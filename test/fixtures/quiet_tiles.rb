class Pamphlet::QuietTiles < Pamphlet::TileLayer
  class << self
    attr_accessor :requested
  end

  def on_mounted
    nil
  end

  def fetch_download(url)
    self.class.requested << url
    nil
  end


  def drag(event)
    @pointer = [event.pos.x.to_f, event.pos.y.to_f]
    super
  end

  def render(canvas, &block)
    unless tile_bounds.nil?
      ink = Hokusai::Color.new(60, 60, 60)
      tiles = tile_bounds.collection(zoom)

      draw do
        tiles.each do |tile|
          x = (tile.screen.center.x - tiles.offset.x).to_f
          y = (tile.screen.center.y - tiles.offset.y).to_f

          line(x, y, x + 256.0, y) { |c| c.color = ink; c.width = 1.0 }
          line(x, y, x, y + 256.0) { |c| c.color = ink; c.width = 1.0 }
          text("#{zoom}/#{tile.map.min.x.to_i}/#{tile.map.min.y.to_i}", x + 10.0, y + 10.0) do |c|
            c.color = ink
            c.size = 20
          end
        end

        if @pointer
          circle(@pointer[0], @pointer[1], 8.0) { |c| c.color = [220, 60, 40] }
        end
      end
    end

    super(canvas, &block)
  end
end
