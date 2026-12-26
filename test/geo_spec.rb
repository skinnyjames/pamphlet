class GeoSpec < Pamphlet::Test
  let(:columbus) { Pamphlet::LatLng.new(39.9612, -82.9988) }
  let(:crs) { Pamphlet::EPSG3857 }

  test "the world is one tile at zoom 0" do
    point = crs.lat_lng_to_point(Pamphlet::LatLng.new(0, 0), 0)

    expect(point.x.round(6)).to eql(0.5)
    expect(point.y.round(6)).to eql(0.5)
  end

  test "projects to the real tile numbers" do
    point = crs.lat_lng_to_point(columbus, 13).floor

    expect([point.x, point.y]).to eql([2207, 3102])
  end

  test "projecting and back gives the same place" do
    [0, 5, 13, 19].each do |zoom|
      point = crs.lat_lng_to_point(columbus, zoom)

      expect(crs.point_to_lat_lng(point, zoom)).to eql(columbus)
    end
  end

  test "to_bounds surrounds the point" do
    bounds = columbus.to_bounds(1000)

    expect(bounds.contains(columbus)).to eql(true)
    expect(bounds.center).to eql(columbus)
    expect((bounds.north_east.lat - bounds.south_west.lat).round(4)).to eql(0.009)
  end

  test "bounds don't contain a box that sticks out" do
    ohio = Pamphlet::LatLngBounds.new([38.4, -84.8], [42.0, -80.5])

    expect(ohio.contains(Pamphlet::LatLngBounds.new([39.0, -84.0], [40.0, -82.0]))).to eql(true)
    expect(ohio.contains(Pamphlet::LatLngBounds.new([39.0, -84.0], [40.0, -70.0]))).to eql(false)
  end

  test "tile bounds convert to the right corners" do
    nw = crs.lat_lng_to_point(Pamphlet::LatLng.new(40, -83), 5)
    se = crs.lat_lng_to_point(Pamphlet::LatLng.new(39, -82), 5)
    bounds = Pamphlet::Bounds.new(nw, se).to_lat_lng_bounds(crs, 5)

    expect(bounds.south_west).to eql(Pamphlet::LatLng.new(39, -83))
    expect(bounds.north_east).to eql(Pamphlet::LatLng.new(40, -82))
  end

  test "distance between points" do
    expect(Pamphlet::Point.new(0, 0).distance_to(Pamphlet::Point.new(3, 4))).to eql(5.0)
  end
end