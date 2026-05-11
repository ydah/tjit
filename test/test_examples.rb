require_relative "test_helper"

class TestExamples < Minitest::Test
  def setup
    @interpreter = TJIT::Interpreter.new
  end

  def test_sum_to_n
    program = TJIT::Examples.sum_to_n

    assert_equal 0, @interpreter.call(program, 0)
    assert_equal 15, @interpreter.call(program, 5)
    assert_equal 5050, @interpreter.call(program, 100)
  end

  def test_factorial
    program = TJIT::Examples.factorial

    assert_equal 1, @interpreter.call(program, 0)
    assert_equal 1, @interpreter.call(program, 1)
    assert_equal 120, @interpreter.call(program, 5)
    assert_equal 479001600, @interpreter.call(program, 12)
  end

  def test_countdown
    program = TJIT::Examples.countdown

    assert_equal 0, @interpreter.call(program, 0)
    assert_equal 0, @interpreter.call(program, 1)
    assert_equal 0, @interpreter.call(program, 100)
  end

  def test_program_lookup
    TJIT::Examples.names.each do |name|
      assert_instance_of TJIT::Program, TJIT::Examples.program(name)
    end

    assert_raises(ArgumentError) { TJIT::Examples.program("unknown") }
  end
end
