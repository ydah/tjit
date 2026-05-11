module TJIT
  class Instruction
    VALID_OPS = %i[
      push_i load store add sub mul le eq jmp jz label ret
    ].freeze

    attr_reader :op, :operand

    def initialize(op, operand = nil)
      @op = op.to_sym
      raise ArgumentError, "unknown instruction: #{op.inspect}" unless VALID_OPS.include?(@op)

      @operand = operand
    end

    def ==(other)
      other.is_a?(Instruction) && op == other.op && operand == other.operand
    end

    alias eql? ==

    def hash
      [op, operand].hash
    end

    def inspect
      if operand.nil?
        "#<#{self.class} #{op}>"
      else
        "#<#{self.class} #{op} #{operand.inspect}>"
      end
    end
  end
end
