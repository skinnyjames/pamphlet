require_relative "../src/pamphlet"
require_relative "./fixtures/quiet_tiles"
require_relative "./fixtures/quiet_geojson"

module Pamphlet
  module Screenshots
    extend Theorem::Control::Reporter

    class << self
      attr_accessor :current
    end

    subscribe :test_started do |test|
      Screenshots.current = test
    end

    subscribe :suite_finished do |results, _duration|
      results.select(&:failed?).each do |result|
        file = result.test.notary.read("screenshot")
        puts "#{result.full_name}: #{file}" if file
      end
    end
  end

  module Harness
    include Theorem::Control::Harness

    load_tests do |options|
      Dir.glob("./test/**/*.rb") do |file|
        eval File.read(file) if file =~ /spec\.rb$/
      end

      Pamphlet::Hypothesis.registry
    end
  end
    
  module Hypothesis
    include Harness
    include Theorem::Control::Hypothesis
    include Theorem::StdoutReporter
    include Pamphlet::Screenshots
  end

  class Test
    include Hypothesis
    include Matchers
    include Hokusai::Automation::Testing

    # Save screenshot on failure
    def with_app(klass, **args, &block)
      super(klass, **args) do |client, app|
        begin
          block.call(client, app)
        rescue StandardError => ex
          test = Pamphlet::Screenshots.current
          name = test.full_name.gsub("::", "-").gsub(" ", "_").gsub("/", "-").gsub("'", "")
          file = "failure-#{name}.png"

          Hokusai.screenshot(file)
          test.notate { |note| note.write("screenshot", file) }
          raise ex
        end
      end
    end
  end
end

def get_block_by_type(block, type)
  return block if (block.node.ast.type == type) || (block.node.portal&.ast&.has_if_condition? && block.node.portal&.ast&.type == type)

  block.children.each do |child|
    if b = get_block_by_type(child, type)
      return b
    end
  end

  nil
end

def get_blocks_by_type(block, type, results = [])
  if block.node.ast.type == type
    results << block

    return
  end

  block.children.each do |child|
    get_blocks_by_type(child, type, results)
  end

  results
end

module Hokusai::Automation::DriverCommands
  class TriggerMouseDrag < Base
    include MouseMethods

    STEPS = ENV["SLOW"] ? 180 : 20

    def location
      state[:uuid]
    end

    def on_complete
      done?
    end

    def execute(blocks, canvas, input)
      return unless matches_block(blocks[0])

      @step ||= 0
      @from ||= [canvas.x + canvas.width / 2.0, canvas.y + canvas.height / 2.0]
      to_x = state[:x] || @from[0]
      to_y = state[:y] || @from[1]

      if @step > STEPS
        mouse_move(to_x, to_y, input)
        trigger_mouse(input, down: false, up: true, released: true)
        done!
        return
      end

      progress = @step / STEPS.to_f
      mouse_move(@from[0] + (to_x - @from[0]) * progress, @from[1] + (to_y - @from[1]) * progress, input)
      trigger_mouse(input, down: true, up: false, clicked: @step.zero?)

      @step += 1
    end
  end
end

passed = Pamphlet::Hypothesis.run!.zero?

unless passed
  puts "\n"

  raise "Failed run"
end