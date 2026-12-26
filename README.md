# Pamphlet

A port of [Leaflet](https://leafletjs.com) for [hokusai-pocket](https://github.com/skinnyjames/hokusai-pocket). 

![Pamphlet showing downtown Columbus](demo/screenshot.png)

## Install

Add it to your `Pocketfile`

```ruby
import do
  remote github: "skinnyjames/pamphlet", branch: "main"
end
```

and run `hokusai-pocket install`.

## Usage

```ruby
class App < Hokusai::Block
  style <<~EOF
  [style]
    tiles {
      url: "https://tile.openstreetmap.org/{z}/{x}/{y}.png";
    }
  EOF

  template <<~EOF
  [template]
    map { :control="map" }
      tile_layer { ...tiles :headers="headers" }
      geojson_layer { :data="places" }
      attribution { :content="credit" }
  EOF

  uses(
    map: Hokusai.deps.Pamphlet.Map,
    tile_layer: Hokusai.deps.Pamphlet.TileLayer,
    geojson_layer: Hokusai.deps.Pamphlet.GeoJSONLayer,
    attribution: Hokusai.deps.Pamphlet.AttributionLayer
  )

  attr_reader :map, :places

  def initialize(**args)
    center = Hokusai.deps.Pamphlet.LatLng.new(39.9655, -83.0030)

    @map = Hokusai.deps.Pamphlet.Control.new(center, zoom: 14)
    @places = {
      "type" => "Feature",
      "properties" => { "marker-color" => "#b4532a", "marker-radius" => 9 },
      "geometry" => { "type" => "Point", "coordinates" => [-82.9988, 39.9614] }
    }

    super
  end

  def credit = "© OpenStreetMap contributors"

  # OpenStreetMap blocks apps that don't say who they are. Use your own!
  def headers
    { "User-Agent" => "MyApp/1.0 (+https://example.com)" }
  end
end

Hokusai::Backend.run(App) do |config|
  config.title = "My map"
  config.width = 800
  config.height = 600
  config.event_waiting = false

  config.after_load do
    Hokusai.fonts.register "default", Hokusai::Backend::Font.default
    Hokusai.fonts.activate "default"
  end
end
```

Drag to pan and scroll to zoom.

## Moving the map

Use the control to adjust the map

```ruby
@map.center = Hokusai.deps.Pamphlet.LatLng.new(41.4993, -81.6944)
@map.zoom = 12
@map.zoom_in
```

If you don't pass a `control`, `Map` makes its own from the `center` and `zoom` props. Those only set where it starts.

There are currently no map controls (zoom in/out, address search, etc) provided.  Please consider writing them.

## Drawing your own points

`GeoJSONLayer` emits `point` before it draws each one. Call `event.stop` to skip the normal circle.

```
geojson_layer { :data="places" @point="draw_place" }
```

```ruby
def draw_place(event)
  event.layer.circle(event.pos.x, event.pos.y, 12.0) do |command| 
    command.color = [220, 60, 40]
  end
  event.stop
end
```

This runs for every point on every frame, so only draw in it.

## Map data

Tiles are saved in `./tile-downloads`. Set the `downloads_path` prop on the `TileLayer` to change that, and consider adding the folder to your `.gitignore`.

If you use OpenStreetMap, their [tile policy](https://operations.osmfoundation.org/policies/tiles/) asks for a real `User-Agent` and visible credit.

## Tests

`hokusai-pocket run:target=test/test.rb`

## License

Pamphlet's license is MIT
Leaflet's license is in `leaflet.license`.
