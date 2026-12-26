class MapSpec < Pamphlet::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Pamphlet::Map) do
          id "map"
          prop(:control) { @map }

          child(Pamphlet::MarkerLayer) do
            prop(:marker) { @map.center }
          end
        end
      end

      attr_reader :map

      def initialize(**args)
        @map = Pamphlet::Control.new(Pamphlet::LatLng.new(39.9612, -82.9988))
        super
      end
    end
  end

  test "uses the control it's given" do
    with_app(klass) do |client, app|
      client.block("#map")
      expect(app.map.bounds).not_to be(nil)
    end
  end

  test "moving the center moves the map" do
    with_app(klass) do |client, app|
      cleveland = Pamphlet::LatLng.new(41.4993, -81.6944)
      app.map.center = cleveland
      client.block("#map")

      expect(app.map.bounds.center).to eql(cleveland)
    end
  end
end