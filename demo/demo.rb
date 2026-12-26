require_relative "../src/pamphlet"

class Demo < Hokusai::Block
  template do
    child(Pamphlet::Map) do
      prop(:control) { @map }

      child(Pamphlet::TileLayer) do
        prop(:url) { "https://tile.openstreetmap.org/{z}/{x}/{y}.png" }
        prop(:headers) { headers }
      end

      child(Pamphlet::GeoJSONLayer) do
        prop(:data) { @places }

        on(:point) do |event|
          draw_name(event)
        end
      end

      child(Pamphlet::AttributionLayer) do
        prop(:content) { "© OpenStreetMap contributors" }
      end
    end
  end

  def initialize(**args)
    @map = Pamphlet::Control.new(Pamphlet::LatLng.new(39.9655, -83.0030), zoom: 14)
    @places = {
      "type" => "FeatureCollection",
      "features" => [
        place("Statehouse", 39.9614, -82.9988, "#b4532a"),
        place("North Market", 39.9718, -83.0043, "#7f8f5e"),
        place("COSI", 39.9597, -83.0073, "#d8822e")
      ]
    }

    super
  end

  # OpenStreetMap blocks apps that don't say who they are. Use your own!
  def headers
    { "User-Agent" => "PamphletDemo/0.1 (+https://github.com/skinnyjames/pamphlet)" }
  end

  def place(name, lat, lng, color)
    {
      "type" => "Feature",
      "properties" => { "name" => name, "marker-color" => color, "marker-radius" => 9 },
      "geometry" => { "type" => "Point", "coordinates" => [lng, lat] }
    }
  end

  # Adds a label. The layer still draws its circle, since we don't call event.stop
  def draw_name(event)
    event.layer.text(event.props["name"], event.pos.x + 14.0, event.pos.y - 9.0) do |command|
      command.color = Hokusai::Color.new(40, 40, 40)
      command.size = 18
    end
  end
end

Hokusai::Backend.run(Demo) do |config|
  config.title = "Pamphlet"
  config.config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_MSAA_4X_HINT
  config.width = 800
  config.height = 600
  config.fps = 60
  config.event_waiting = false

  config.after_load do
    Hokusai.fonts.register "default", Hokusai::Backend::Font.default
    Hokusai.fonts.activate "default"
  end
end