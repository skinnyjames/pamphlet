
class TileLayerSpec < Pamphlet::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Pamphlet::Map) do
          prop(:control) { @map }

          child(Pamphlet::QuietTiles) do
            id "tiles"
            prop(:url) { "https://tiles.test/{z}/{x}/{y}.png" }
          end
        end
      end

      attr_reader :map

      def initialize(**args)
        Pamphlet::QuietTiles.requested = []
        @map = Pamphlet::Control.new(Pamphlet::LatLng.new(39.9612, -82.9988), zoom: 13)
        super
      end
    end
  end

  test "asks for the tile in the middle of the map" do
    with_app(klass) do |client, app|
      client.block("#tiles")

      expect(Pamphlet::QuietTiles.requested).to include("https://tiles.test/13/2207/3102.png")
    end
  end

  test "zooming asks for the next level" do
    with_app(klass) do |client, app|
      app.map.zoom_in
      client.block("#tiles")

      expect(Pamphlet::QuietTiles.requested).to include("https://tiles.test/14/4414/6204.png")
    end
  end

  test "dragging diagonally carries the map with the pointer" do
    with_app(klass) do |client, app|
      columbus = app.map.center

      client.block("#tiles").drag_to(350.0, 350.0)
      client.block("#tiles")

      pos = app.map.bounds.lat_lng_to_screen(columbus, app.map.zoom)

      expect((pos.x - 350.0).abs < 1.0).to eql(true)
      expect((pos.y - 350.0).abs < 1.0).to eql(true)
    end
  end

  test "dragging right moves the map west" do
    with_app(klass) do |client, app|
      client.block("#tiles").drag_to(350.0, 250.0)
      client.block("#tiles")

      expect(app.map.center.lng < -82.9988).to eql(true)
      expect((app.map.center.lat - 39.9612).abs < 0.01).to eql(true)
    end
  end

  test "scrolling zooms in and out" do
    with_app(klass) do |client, app|
      client.block("#tiles").scroll(1.0)
      client.block("#tiles")
      expect(app.map.zoom).to eql(14)

      client.block("#tiles").scroll(-1.0)
      client.block("#tiles")
      expect(app.map.zoom).to eql(13)
    end
  end
end