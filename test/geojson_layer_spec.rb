

class GeoJSONSpec < Pamphlet::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Pamphlet::Map) do
          prop(:control) { @map }

          child(Pamphlet::QuietGeoJSON) do
            id "geojson"
            prop(:data) { @data }
    
            on(:point) do |event|
              if event.props["kind"] == "car"
                @cars << [event.pos.x.round, event.pos.y.round, event.props["heading"]]
                event.stop
              end
            end
          end
        end
      end

      attr_accessor :data, :cars
      attr_reader :map

      def initialize(**args)
        @cars = []
        @map = Pamphlet::Control.new(Pamphlet::LatLng.new(39.9612, -82.9988), zoom: 13)
        super
      end
    end
  end

  # draws the data and returns the layer's class, which has what was drawn
  def drawn(client, app, data)
    app.data = data
    client.block("#geojson")
    client.block("#geojson")

    Pamphlet::QuietGeoJSON
  end

  # [lng, lat] of a spot on the screen, so tests can be written in pixels
  def at(app, x, y)
    crs = app.map.crs
    center = crs.lat_lng_to_point(app.map.center, app.map.zoom)
    point = Pamphlet::Point.new(center.x + (x - 250.0) / 256, center.y + (y - 250.0) / 256)
    latlng = crs.point_to_lat_lng(point, app.map.zoom)

    [latlng.lng, latlng.lat]
  end

  test "no data draws nothing" do
    with_app(klass) do |client, app|
      layer = drawn(client, app, nil)

      expect(layer.points).to eql([])
      expect(layer.lines).to eql([])
    end
  end

  test "a point lands on its coordinates" do
    with_app(klass) do |client, app|
      layer = drawn(client, app, { "type" => "Point", "coordinates" => [-82.9988, 39.9612] })

      expect(layer.points).to eql([[250, 250]])
    end
  end

  test "points spread out when zooming in" do
    with_app(klass) do |client, app|
      point = { "type" => "Point", "coordinates" => at(app, 300, 230) }
      expect(drawn(client, app, point).points).to eql([[300, 230]])

      app.map.zoom_in
      expect(drawn(client, app, point).points).to eql([[350, 210]])
    end
  end

  test "a line follows its coordinates" do
    with_app(klass) do |client, app|
      spots = [[100, 100], [250, 300], [400, 150]]
      layer = drawn(client, app, { "type" => "LineString", "coordinates" => spots.map { |x, y| at(app, x, y) } })

      expect(layer.lines.map { |line| line[:run] }).to eql([spots])
    end
  end

  test "a line that leaves and comes back is drawn in two parts" do
    with_app(klass) do |client, app|
      spots = [[250, 100], [900, 100], [900, 400], [250, 400]]
      layer = drawn(client, app, { "type" => "LineString", "coordinates" => spots.map { |x, y| at(app, x, y) } })

      expect(layer.lines.map { |line| line[:run] }).to eql([[[250, 100], [900, 100]], [[900, 400], [250, 400]]])
    end
  end

  test "a line off the screen isn't drawn" do
    with_app(klass) do |client, app|
      layer = drawn(client, app, { "type" => "LineString", "coordinates" => [at(app, 900, 100), at(app, 1200, 400)] })

      expect(layer.lines).to eql([])
    end
  end

  test "feature collections use each feature's own style" do
    with_app(klass) do |client, app|
      line = { "type" => "LineString", "coordinates" => [at(app, 100, 100), at(app, 400, 400)] }
      layer = drawn(client, app, {
        "type" => "FeatureCollection",
        "features" => [
          { "type" => "Feature", "properties" => { "stroke" => "#ff8000", "stroke-width" => 2 }, "geometry" => line },
          { "type" => "Feature", "properties" => nil, "geometry" => line },
          { "type" => "Feature", "properties" => {}, "geometry" => nil }
        ]
      })

      expect(layer.lines.size).to eql(2)
      expect(layer.lines[0][:color]).to eql([255, 128, 0])
      expect(layer.lines.map { |drawn| drawn[:width] }).to eql([2.0, 6.0])
    end
  end

  test "polygons draw every ring" do
    with_app(klass) do |client, app|
      outer = [[100, 100], [400, 100], [400, 400], [100, 100]]
      hole = [[200, 200], [300, 200], [300, 300], [200, 200]]
      rings = [outer, hole].map { |ring| ring.map { |x, y| at(app, x, y) } }
      layer = drawn(client, app, { "type" => "Polygon", "coordinates" => rings })

      expect(layer.lines.map { |line| line[:run] }).to eql([outer, hole])
    end
  end

  test "multipolygons draw every polygon" do
    with_app(klass) do |client, app|
      one = [[100, 100], [200, 100], [200, 200], [100, 100]]
      two = [[300, 300], [400, 300], [400, 400], [300, 300]]
      polygons = [one, two].map { |ring| [ring.map { |x, y| at(app, x, y) }] }
      layer = drawn(client, app, { "type" => "MultiPolygon", "coordinates" => polygons })

      expect(layer.lines.map { |line| line[:run] }).to eql([one, two])
    end
  end

  test "new data replaces the old" do
    with_app(klass) do |client, app|
      drawn(client, app, { "type" => "Point", "coordinates" => at(app, 100, 100) })
      layer = drawn(client, app, { "type" => "Point", "coordinates" => at(app, 400, 400) })

      expect(layer.points).to eql([[400, 400]])
    end
  end

  test "an app can draw its own points" do
    with_app(klass) do |client, app|
      car = { "type" => "Point", "coordinates" => at(app, 300, 200) }
      drawn(client, app, { "type" => "Feature", "properties" => { "kind" => "car", "heading" => 90 }, "geometry" => car })

      expect(app.cars.uniq).to eql([[300, 200, 90]])
    end
  end
end