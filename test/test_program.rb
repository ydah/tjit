require_relative "test_helper"

class TestProgram < Minitest::Test
  def test_instruction_equality
    assert_equal TJIT::Instruction.new(:push_i, 1), TJIT::Instruction.new("push_i", 1)
    refute_equal TJIT::Instruction.new(:push_i, 1), TJIT::Instruction.new(:push_i, 2)
  end

  def test_builder_creates_program
    program = TJIT::Program.build(name: "n_plus_one", local_count: 1) do |b|
      b.load 0
      b.push_i 1
      b.add
      b.ret
    end

    assert_equal "n_plus_one", program.name
    assert_equal 1, program.local_count
    assert_equal [
      TJIT::Instruction.new(:load, 0),
      TJIT::Instruction.new(:push_i, 1),
      TJIT::Instruction.new(:add),
      TJIT::Instruction.new(:ret)
    ], program.instructions
  end

  def test_invalid_local_index_is_rejected
    assert_raises(ArgumentError) do
      TJIT::Program.build(name: "bad", local_count: 1) do |b|
        b.load 1
        b.ret
      end
    end
  end

  def test_duplicate_label_is_rejected
    assert_raises(ArgumentError) do
      TJIT::Program.build(name: "bad", local_count: 1) do |b|
        b.label :again
        b.label :again
        b.ret
      end
    end
  end
end
