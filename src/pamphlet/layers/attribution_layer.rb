module Pamphlet
  class AttributionLayer < Hokusai::Block
    template <<~EOF
    [template]
      virtual
    EOF

    computed! :content
    computed :size, default: 12, convert: proc(&:to_i)
    computed :color, default: [60, 60, 60], convert: Hokusai::Color
    computed :background, default: [255, 255, 255, 200], convert: Hokusai::Color

    PADDING = 4.0

    def initialize(**args)
      super
      
      node.meta.set_prop(:z, "4")
      node.meta.set_prop(:ztarget, "parent")
    end

    def render(canvas)
      width, height = Hokusai.fonts.active.measure(content, size)
      w = width + PADDING * 2
      h = height + PADDING * 2
      x = canvas.x + canvas.width - w
      y = canvas.y + canvas.height - h

      draw do
        rect(x, y, w, h) { |command| command.color = background }
        text(content, x + PADDING, y + PADDING) do |command|
          command.color = color
          command.size = size
        end
      end

      yield canvas
    end
  end
end
