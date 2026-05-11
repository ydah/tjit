require_relative "test_helper"

class TestAssembler < Minitest::Test
  def test_forward_jump_patch
    asm = TJIT::Assembler.new
    asm.jmp :done
    asm.emit_u8 0x90
    asm.label :done

    assert_equal [0xe9, 0x01, 0x00, 0x00, 0x00, 0x90], asm.to_binary.bytes
  end

  def test_backward_jump_patch
    asm = TJIT::Assembler.new
    asm.label :loop
    asm.emit_u8 0x90
    asm.jmp :loop

    assert_equal [0x90, 0xe9, 0xfa, 0xff, 0xff, 0xff], asm.to_binary.bytes
  end

  def test_forward_jz_patch
    asm = TJIT::Assembler.new
    asm.jz :done
    asm.emit_u8 0x90
    asm.label :done

    assert_equal [0x0f, 0x84, 0x01, 0x00, 0x00, 0x00, 0x90], asm.to_binary.bytes
  end

  def test_undefined_label_raises
    asm = TJIT::Assembler.new
    asm.jmp :missing

    assert_raises(TJIT::Assembler::Error) { asm.to_binary }
  end

  def test_emit_i32_is_little_endian
    asm = TJIT::Assembler.new
    asm.emit_i32(-2)

    assert_equal [0xfe, 0xff, 0xff, 0xff], asm.to_binary.bytes
  end
end
