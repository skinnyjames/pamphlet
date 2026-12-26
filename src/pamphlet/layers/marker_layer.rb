module Pamphlet
  class MarkerLayer < Hokusai::Block
    template <<~EOF
    [template]
      virtual
    EOF

    computed :marker, default: nil
    computed :color, default: [44, 68, 224], convert: Hokusai::Color

    inject :map_control, :control

    def render(canvas)
      return yield(canvas) if marker.nil? || control.bounds.nil?

      pos = control.bounds.lat_lng_to_screen(marker, control.zoom)

      draw do
        circle(pos.x, pos.y, 5.0) { |command| command.color = color }
      end

      yield canvas
    end

    def initialize(**args)
      super
      
      node.meta.set_prop(:z, "3")
      node.meta.set_prop(:ztarget, "parent")
    end
  end
end