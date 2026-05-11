module TJIT
  class Interpreter
    class Error < StandardError; end

    def call(program, arg0)
      labels = resolve_labels(program)
      stack = []
      locals = Array.new(program.local_count, 0)
      locals[0] = Int64.wrap(arg0)
      pc = 0

      while pc < program.instructions.length
        instruction = program.instructions[pc]

        case instruction.op
        when :push_i
          stack << Int64.wrap(instruction.operand)
        when :load
          stack << load_local(locals, instruction.operand)
        when :store
          locals[instruction.operand] = pop(stack)
        when :add
          binary(stack) { |a, b| a + b }
        when :sub
          binary(stack) { |a, b| a - b }
        when :mul
          binary(stack) { |a, b| a * b }
        when :le
          binary(stack) { |a, b| a <= b ? 1 : 0 }
        when :eq
          binary(stack) { |a, b| a == b ? 1 : 0 }
        when :jmp
          pc = label_position(labels, instruction.operand)
          next
        when :jz
          pc = pop(stack).zero? ? label_position(labels, instruction.operand) : pc + 1
          next
        when :label
          # Labels are compile-time markers and have no runtime effect.
        when :ret
          return pop(stack)
        else
          raise Error, "unknown instruction: #{instruction.op.inspect}"
        end

        pc += 1
      end

      raise Error, "program ended without ret"
    end

    private

    def resolve_labels(program)
      program.instructions.each_with_index.each_with_object({}) do |(instruction, index), labels|
        next unless instruction.op == :label

        if labels.key?(instruction.operand)
          raise Error, "duplicate label: #{instruction.operand.inspect}"
        end

        labels[instruction.operand] = index
      end
    end

    def load_local(locals, index)
      raise Error, "local index out of range: #{index}" unless index.between?(0, locals.length - 1)

      locals[index]
    end

    def pop(stack)
      raise Error, "stack underflow" if stack.empty?

      stack.pop
    end

    def binary(stack)
      b = pop(stack)
      a = pop(stack)
      stack << Int64.wrap(yield(a, b))
    end

    def label_position(labels, name)
      labels.fetch(name) do
        raise Error, "undefined label: #{name.inspect}"
      end
    end
  end
end
