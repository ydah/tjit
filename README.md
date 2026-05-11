# TJIT

TJIT is a tiny JIT compiler for learning purposes.

It includes a bytecode VM written in Ruby and a JIT compiler that translates that bytecode to x86-64 machine code.

This project is not for production use. It is a compact codebase for understanding what a simple JIT compiler does.

## Requirements

- Ruby 3.x or newer
- Ruby standard library only
- x86-64 Linux or macOS for JIT execution

On other platforms the interpreter works, while JIT tests and benchmark execution are skipped or reported as unavailable.

## Quick Start

```bash
ruby -Ilib -e 'require "tjit"; puts TJIT::VERSION'
ruby examples/sum_to_n.rb 100
ruby examples/factorial.rb 5
```

## Tests

Run one test file:

```bash
ruby -Ilib:test test/test_interpreter.rb
```

Run all tests:

```bash
ruby -Ilib:test -e 'Dir["test/test_*.rb"].sort.each { |f| require_relative f }'
```

JIT tests call `TJIT.jit_available?` and skip automatically on unsupported platforms.

## CI

GitHub Actions runs the test suite on Ruby 3.2, 3.3, and 3.4 on x86-64 Ubuntu. The workflow also runs the examples, a small benchmark smoke test, and a Docker image test.

## x86-64 Docker Verification

On non-x86-64 hosts, such as Apple Silicon Macs, Docker can run the test suite in a Linux x86-64 container:

```bash
docker buildx build --platform linux/amd64 --load -t tjit-amd64 .
docker run --rm --platform linux/amd64 tjit-amd64
```

This is useful for verifying native JIT correctness on the x86-64 Linux ABI. If the host uses CPU emulation, benchmark timings should not be treated as representative.

You can also check the platform gate directly:

```bash
docker run --rm --platform linux/amd64 tjit-amd64 ruby -Ilib -e 'require "tjit"; puts TJIT.jit_available?'
```

## Benchmark

The benchmark is intentionally outside `lib/` so benchmark logic does not mix with the JIT implementation.

```bash
ruby bench/benchmark.rb --program sum_to_n --n 10000 --iterations 10000
ruby bench/benchmark.rb --program factorial --n 12 --iterations 100000
ruby bench/benchmark.rb --program countdown --n 100000 --iterations 1000
```

CSV output:

```bash
ruby bench/benchmark.rb --program sum_to_n --csv
```

The benchmark reports compile time and execution time separately. JIT execution time does not include compile time.

## Supported Bytecode

TJIT supports signed 64-bit integer values, one function argument, local variables, a stack, arithmetic, comparisons, labels, jumps, and return:

```text
push_i load store add sub mul le eq jmp jz label ret
```

Overflow wraps to signed 64-bit integer semantics in both the interpreter and native code.
