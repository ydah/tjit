require "fiddle"

module TJIT
  class JittedFunction
    def initialize(memory)
      @memory = memory
      @function = Fiddle::Function.new(
        @memory.pointer,
        [Fiddle::TYPE_LONG_LONG],
        Fiddle::TYPE_LONG_LONG
      )
    end

    def call(arg0)
      Int64.wrap(@function.call(Int64.wrap(arg0)))
    end

    def free
      @memory.free
    end
  end
end
