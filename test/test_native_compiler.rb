require_relative "test_helper"

class TestNativeCompiler < Minitest::Test
  def setup
    skip "JIT is only available on x86-64 Linux or macOS" unless TJIT.jit_available?

    @interpreter = TJIT::Interpreter.new
    @compiler = TJIT::NativeCompiler.new
  end

  def test_executable_memory_runs_handwritten_function
    bytes = [
      0x48, 0x89, 0xf8,       # mov rax, rdi
      0x48, 0x83, 0xc0, 0x01, # add rax, 1
      0xc3                    # ret
    ].pack("C*")
    memory = TJIT::ExecutableMemory.allocate(bytes)
    function = TJIT::JittedFunction.new(memory)

    assert_equal 42, function.call(41)
  ensure
    function&.free
  end

  def test_constant_program
    program = TJIT::Program.build(name: "const", local_count: 1) do |b|
      b.push_i 42
      b.ret
    end

    assert_equal 42, @compiler.compile(program).call(0)
  end

  def test_n_plus_one
    program = TJIT::Program.build(name: "n_plus_one", local_count: 1) do |b|
      b.load 0
      b.push_i 1
      b.add
      b.ret
    end

    jitted = @compiler.compile(program)
    assert_equal 42, jitted.call(41)
  end

  def test_examples_match_interpreter
    [TJIT::Examples.sum_to_n, TJIT::Examples.factorial, TJIT::Examples.countdown].each do |program|
      jitted = @compiler.compile(program)

      [0, 1, 2, 3, 10, 12, 100].each do |n|
        expected = @interpreter.call(program, n)
        actual = jitted.call(n)
        assert_equal expected, actual, "#{program.name}(#{n})"
      end
    end
  end
end
