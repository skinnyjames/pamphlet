require_relative "./pamphlet/error"
require_relative "./pamphlet/geo"
require_relative "./pamphlet/geometry"
require_relative "./pamphlet/layers"
require_relative "./pamphlet/control"

module Pamphlet
  class Map < Hokusai::Block
    template <<~EOF
    [template]
      slot
    EOF

    uses(vblock: Hokusai::Blocks::Vblock)

    computed :control
    computed :center, default: [39.961180, -82.998790], convert: LatLng
    computed :zoom, default: 2, convert: proc(&:to_i)
    provide :map_control, :map_control

    def map_control
      control || (@control ||= Control.new(center, zoom: zoom))
    end

    def before_updated
      if map_control.center_changed
        map_control.update_bounds!
        map_control.center_changed = false
      end
    end

    def on_resize(canvas)
      map_control.resize(canvas)
    end

    def render(canvas)
      on_resize(canvas) if map_control.bounds_size.nil?

      yield canvas
    end
  end
end
