module TJIT
  class Program
    SIGNED_I32_MIN = -(1 << 31)
    SIGNED_I32_MAX = (1 << 31) - 1

    attr_reader :name, :local_count, :instructions

    def self.build(name:, local_count:)
      raise ArgumentError, "block required" unless block_given?

      builder = Builder.new(name: name, local_count: local_count)
      yield builder
      builder.to_program
    end

    def initialize(name:, local_count:, instructions:)
      @name = String(name)
      @local_count = Integer(local_count)
      raise ArgumentError, "local_count must be at least 1" if @local_count < 1

      @instructions = instructions.map do |instruction|
        unless instruction.is_a?(Instruction)
          raise ArgumentError, "instruction must be a TJIT::Instruction"
        end

        instruction
      end.freeze

      validate!
    end

    def labels
      @labels ||= instructions.each_with_index.each_with_object({}) do |(instruction, index), table|
        next unless instruction.op == :label

        if table.key?(instruction.operand)
          raise ArgumentError, "duplicate label: #{instruction.operand.inspect}"
        end

        table[instruction.operand] = index
      end.freeze
    end

    private

    def validate!
      instructions.each do |instruction|
        case instruction.op
        when :push_i
          validate_i32!(instruction.operand)
        when :load, :store
          validate_local_index!(instruction.operand)
        when :jmp, :jz, :label
          validate_label_name!(instruction.operand)
        else
          validate_no_operand!(instruction)
        end
      end

      labels
    end

    def validate_i32!(value)
      value = Integer(value)
      return if value.between?(SIGNED_I32_MIN, SIGNED_I32_MAX)

      raise ArgumentError, "push_i immediate out of signed 32-bit range: #{value}"
    end

    def validate_local_index!(index)
      index = Integer(index)
      return if index.between?(0, local_count - 1)

      raise ArgumentError, "local index out of range: #{index}"
    end

    def validate_label_name!(name)
      return if name.is_a?(Symbol)

      raise ArgumentError, "label name must be a Symbol: #{name.inspect}"
    end

    def validate_no_operand!(instruction)
      return if instruction.operand.nil?

      raise ArgumentError, "#{instruction.op} does not take an operand"
    end
  end
end
