module TJIT
  class Assembler
    class Error < StandardError; end

    SIGNED_I32_MIN = -(1 << 31)
    SIGNED_I32_MAX = (1 << 31) - 1

    def initialize
      @bytes = []
      @labels = {}
      @patches = []
    end

    def emit_u8(value)
      value = Integer(value)
      raise ArgumentError, "byte out of range: #{value}" unless value.between?(0, 0xff)

      @bytes << value
      self
    end

    def emit_i32(value)
      value = Integer(value)
      unless value.between?(SIGNED_I32_MIN, SIGNED_I32_MAX)
        raise ArgumentError, "i32 out of range: #{value}"
      end

      unsigned = value & 0xffff_ffff
      4.times { |shift| emit_u8((unsigned >> (shift * 8)) & 0xff) }
      self
    end

    def emit_bytes(values)
      values.each { |value| emit_u8(value) }
      self
    end

    def label(name)
      name = normalize_label(name)
      raise Error, "duplicate label: #{name.inspect}" if @labels.key?(name)

      @labels[name] = @bytes.length
      self
    end

    def jmp(name)
      emit_u8(0xe9)
      add_rel32_patch(name)
      self
    end

    def jz(name)
      emit_bytes([0x0f, 0x84])
      add_rel32_patch(name)
      self
    end

    def patch!
      @patches.each do |patch|
        target = @labels.fetch(patch.fetch(:label)) do
          raise Error, "undefined label: #{patch.fetch(:label).inspect}"
        end
        offset = patch.fetch(:offset)
        rel32 = target - (offset + 4)
        unless rel32.between?(SIGNED_I32_MIN, SIGNED_I32_MAX)
          raise Error, "relative jump out of signed 32-bit range: #{rel32}"
        end

        write_i32(offset, rel32)
      end

      self
    end

    def to_binary
      patch!
      @bytes.pack("C*")
    end

    private

    def add_rel32_patch(name)
      @patches << { label: normalize_label(name), offset: @bytes.length }
      emit_i32(0)
    end

    def write_i32(offset, value)
      unsigned = value & 0xffff_ffff
      4.times do |shift|
        @bytes[offset + shift] = (unsigned >> (shift * 8)) & 0xff
      end
    end

    def normalize_label(name)
      return name if name.is_a?(Symbol)
      return name.to_sym if name.is_a?(String) && !name.empty?

      raise ArgumentError, "label name must be a Symbol or non-empty String: #{name.inspect}"
    end
  end
end
