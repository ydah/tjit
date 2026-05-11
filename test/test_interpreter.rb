require_relative "test_helper"

class TestInterpreter < Minitest::Test
  def setup
    @interpreter = TJIT::Interpreter.new
  end

  def test_push_i_and_ret
    program = TJIT::Program.build(name: "const", local_count: 1) do |b|
      b.push_i 42
      b.ret
    end

    assert_equal 42, @interpreter.call(program, 0)
  end

  def test_load_store_and_arithmetic
    program = TJIT::Program.build(name: "arithmetic", local_count: 2) do |b|
      b.load 0
      b.push_i 3
      b.add
      b.store 1
      b.load 1
      b.push_i 2
      b.mul
      b.push_i 4
      b.sub
      b.ret
    end

    assert_equal 16, @interpreter.call(program, 7)
  end

  def test_comparisons
    le_program = TJIT::Program.build(name: "le", local_count: 1) do |b|
      b.load 0
      b.push_i 5
      b.le
      b.ret
    end
    eq_program = TJIT::Program.build(name: "eq", local_count: 1) do |b|
      b.load 0
      b.push_i 5
      b.eq
      b.ret
    end

    assert_equal 1, @interpreter.call(le_program, 4)
    assert_equal 1, @interpreter.call(le_program, 5)
    assert_equal 0, @interpreter.call(le_program, 6)
    assert_equal 1, @interpreter.call(eq_program, 5)
    assert_equal 0, @interpreter.call(eq_program, 4)
  end

  def test_jump_loop
    program = TJIT::Examples.sum_to_n

    assert_equal 0, @interpreter.call(program, 0)
    assert_equal 1, @interpreter.call(program, 1)
    assert_equal 55, @interpreter.call(program, 10)
    assert_equal 5050, @interpreter.call(program, 100)
  end

  def test_int64_wraps
    program = TJIT::Program.build(name: "overflow", local_count: 1) do |b|
      b.load 0
      b.push_i 1
      b.add
      b.ret
    end

    assert_equal TJIT::Int64::MIN, @interpreter.call(program, TJIT::Int64::MAX)
  end

  def test_stack_underflow_raises
    program = TJIT::Program.build(name: "bad", local_count: 1) do |b|
      b.add
      b.ret
    end

    assert_raises(TJIT::Interpreter::Error) { @interpreter.call(program, 0) }
  end

  def test_missing_ret_raises
    program = TJIT::Program.build(name: "bad", local_count: 1) do |b|
      b.push_i 1
    end

    assert_raises(TJIT::Interpreter::Error) { @interpreter.call(program, 0) }
  end
end
