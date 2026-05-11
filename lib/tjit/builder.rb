module TJIT
  class Builder
    attr_reader :name, :local_count, :instructions

    def initialize(name:, local_count:)
      @name = String(name)
      @local_count = Integer(local_count)
      raise ArgumentError, "local_count must be at least 1" if @local_count < 1

      @instructions = []
      @defined_labels = {}
    end

    def push_i(value)
      value = Integer(value)
      unless value.between?(Program::SIGNED_I32_MIN, Program::SIGNED_I32_MAX)
        raise ArgumentError, "push_i immediate out of signed 32-bit range: #{value}"
      end

      emit(:push_i, value)
    end

    def load(index)
      emit(:load, local_index(index))
    end

    def store(index)
      emit(:store, local_index(index))
    end

    def add
      emit(:add)
    end

    def sub
      emit(:sub)
    end

    def mul
      emit(:mul)
    end

    def le
      emit(:le)
    end

    def eq
      emit(:eq)
    end

    def jmp(name)
      emit(:jmp, label_name(name))
    end

    def jz(name)
      emit(:jz, label_name(name))
    end

    def label(name)
      name = label_name(name)
      raise ArgumentError, "duplicate label: #{name.inspect}" if @defined_labels.key?(name)

      @defined_labels[name] = true
      emit(:label, name)
    end

    def ret
      emit(:ret)
    end

    def to_program
      Program.new(name: name, local_count: local_count, instructions: instructions)
    end

    private

    def emit(op, operand = nil)
      @instructions << Instruction.new(op, operand)
      self
    end

    def local_index(index)
      index = Integer(index)
      return index if index.between?(0, local_count - 1)

      raise ArgumentError, "local index out of range: #{index}"
    end

    def label_name(name)
      return name if name.is_a?(Symbol)
      return name.to_sym if name.is_a?(String) && !name.empty?

      raise ArgumentError, "label name must be a Symbol or non-empty String: #{name.inspect}"
    end
  end
end
