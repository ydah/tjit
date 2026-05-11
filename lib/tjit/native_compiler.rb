module TJIT
  class NativeCompiler
    class Error < StandardError; end
    class UnsupportedEnvironment < Error; end

    MAX_LOCALS = 15

    def compile(program)
      unless TJIT.jit_available?
        raise UnsupportedEnvironment, "JIT is only available on x86-64 Linux or macOS"
      end

      validate_program!(program)

      asm = Assembler.new
      emit_prologue(asm, program.local_count)
      program.instructions.each { |instruction| emit_instruction(asm, instruction) }
      asm.patch!

      JittedFunction.new(ExecutableMemory.allocate(asm.to_binary))
    end

    private

    def validate_program!(program)
      raise Error, "local_count must be at least 1" if program.local_count < 1
      if program.local_count > MAX_LOCALS
        raise Error, "local_count #{program.local_count} exceeds JIT limit #{MAX_LOCALS}"
      end

      labels = program.labels
      has_ret = false

      program.instructions.each do |instruction|
        case instruction.op
        when :push_i
          value = Integer(instruction.operand)
          unless value.between?(Program::SIGNED_I32_MIN, Program::SIGNED_I32_MAX)
            raise Error, "push_i immediate out of signed 32-bit range: #{value}"
          end
        when :load, :store
          index = Integer(instruction.operand)
          unless index.between?(0, program.local_count - 1)
            raise Error, "local index out of range: #{index}"
          end
        when :jmp, :jz
          raise Error, "undefined label: #{instruction.operand.inspect}" unless labels.key?(instruction.operand)
        when :ret
          has_ret = true
        end
      end

      raise Error, "program has no ret instruction" unless has_ret
    end

    def emit_instruction(asm, instruction)
      case instruction.op
      when :push_i
        emit_push_i(asm, instruction.operand)
      when :load
        emit_load(asm, instruction.operand)
      when :store
        emit_store(asm, instruction.operand)
      when :add
        emit_binary_op(asm, [0x48, 0x01, 0xd0])
      when :sub
        emit_binary_op(asm, [0x48, 0x29, 0xd0])
      when :mul
        emit_binary_op(asm, [0x48, 0x0f, 0xaf, 0xc2])
      when :le
        emit_compare(asm, [0x0f, 0x9e, 0xc0])
      when :eq
        emit_compare(asm, [0x0f, 0x94, 0xc0])
      when :jmp
        asm.jmp(instruction.operand)
      when :jz
        asm.emit_u8(0x58) # pop rax
        asm.emit_bytes([0x48, 0x83, 0xf8, 0x00]) # cmp rax, 0
        asm.jz(instruction.operand)
      when :label
        asm.label(instruction.operand)
      when :ret
        emit_epilogue(asm)
      else
        raise Error, "unknown instruction: #{instruction.op.inspect}"
      end
    end

    def emit_prologue(asm, local_count)
      local_area_size = local_count * 8
      asm.emit_u8(0x55) # push rbp
      asm.emit_bytes([0x48, 0x89, 0xe5]) # mov rbp, rsp
      asm.emit_bytes([0x48, 0x83, 0xec, local_area_size]) # sub rsp, imm8
      emit_mov_local_from_rdi(asm, 0)

      return if local_count == 1

      asm.emit_bytes([0x48, 0x31, 0xc0]) # xor rax, rax
      (1...local_count).each { |index| emit_mov_local_from_rax(asm, index) }
    end

    def emit_epilogue(asm)
      asm.emit_u8(0x58) # pop rax
      asm.emit_bytes([0x48, 0x89, 0xec]) # mov rsp, rbp
      asm.emit_u8(0x5d) # pop rbp
      asm.emit_u8(0xc3) # ret
    end

    def emit_push_i(asm, value)
      asm.emit_u8(0x68)
      asm.emit_i32(value)
    end

    def emit_load(asm, index)
      asm.emit_bytes([0x48, 0x8b, 0x45, local_disp8(index)])
      asm.emit_u8(0x50) # push rax
    end

    def emit_store(asm, index)
      asm.emit_u8(0x58) # pop rax
      emit_mov_local_from_rax(asm, index)
    end

    def emit_binary_op(asm, op_bytes)
      asm.emit_u8(0x5a) # pop rdx
      asm.emit_u8(0x58) # pop rax
      asm.emit_bytes(op_bytes)
      asm.emit_u8(0x50) # push rax
    end

    def emit_compare(asm, setcc_bytes)
      asm.emit_u8(0x5a) # pop rdx
      asm.emit_u8(0x58) # pop rax
      asm.emit_bytes([0x48, 0x39, 0xd0]) # cmp rax, rdx
      asm.emit_bytes(setcc_bytes)
      asm.emit_bytes([0x48, 0x0f, 0xb6, 0xc0]) # movzx rax, al
      asm.emit_u8(0x50) # push rax
    end

    def emit_mov_local_from_rdi(asm, index)
      asm.emit_bytes([0x48, 0x89, 0x7d, local_disp8(index)])
    end

    def emit_mov_local_from_rax(asm, index)
      asm.emit_bytes([0x48, 0x89, 0x45, local_disp8(index)])
    end

    def local_disp8(index)
      (-(index + 1) * 8) & 0xff
    end
  end
end
