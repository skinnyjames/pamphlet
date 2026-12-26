class ControlSpec < Pamphlet::Test
  let(:columbus) { Pamphlet::LatLng.new(39.9612, -82.9988) }
  let(:map) do
    map = Pamphlet::Control.new(columbus, zoom: 13)
    map.resize(Hokusai::Canvas.new(500.0, 800.0))
    map
  end

  test "zoom stays within its limits" do
    map.zoom = 40
    expect(map.zoom).to eql(19)

    map.zoom_in
    expect(map.zoom).to eql(19)

    map.zoom = -3
    expect(map.zoom).to eql(0)
  end

  test "the center is in the middle of the screen at every zoom" do
    [0, 5, 13, 19].each do |zoom|
      point = map.bounds.lat_lng_to_screen(columbus, zoom).round

      expect([point.x, point.y]).to eql([250, 400])
    end
  end

  test "north is up and east is right" do
    middle = map.bounds.lat_lng_to_screen(columbus, 13)
    ne = map.bounds.lat_lng_to_screen(Pamphlet::LatLng.new(39.97, -82.99), 13)

    expect(ne.x > middle.x).to eql(true)
    expect(ne.y < middle.y).to eql(true)
  end

  test "tiles cover the whole screen" do
    tiles = map.bounds.collection(13)
    xs = tiles.map { |tile| tile.screen.center.x - tiles.offset.x }
    ys = tiles.map { |tile| tile.screen.center.y - tiles.offset.y }

    expect(xs.min <= 0 && ys.min <= 0).to eql(true)
    expect(xs.max + 256 >= 500 && ys.max + 256 >= 800).to eql(true)
  end

  test "zooming around a spot keeps it in place" do
    spot = Pamphlet::Point.new(400.0, 100.0)
    center = map.crs.lat_lng_to_point(columbus, 13)
    place = map.crs.point_to_lat_lng(
      Pamphlet::Point.new(center.x + (spot.x - 250.0) / 256, center.y + (spot.y - 400.0) / 256),
      13
    )

    map.zoom_around(spot, 15)
    map.update_bounds!
    pos = map.bounds.lat_lng_to_screen(place, 15)

    expect([pos.x.round, pos.y.round]).to eql([400, 100])
  end
end