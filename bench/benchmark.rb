#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require "csv"
require "optparse"
require "tjit"

options = {
  program: "sum_to_n",
  n: 10_000,
  iterations: 10_000,
  warmup: 100,
  csv: false
}

OptionParser.new do |parser|
  parser.banner = "Usage: ruby bench/benchmark.rb [options]"
  parser.on("--program NAME", "Program: #{TJIT::Examples.names.join(", ")}") { |value| options[:program] = value }
  parser.on("--n N", Integer, "Function argument") { |value| options[:n] = value }
  parser.on("--iterations N", Integer, "Measured calls") { |value| options[:iterations] = value }
  parser.on("--warmup N", Integer, "Warmup calls") { |value| options[:warmup] = value }
  parser.on("--csv", "Print CSV") { options[:csv] = true }
end.parse!

def measure
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  yield
  Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
end

def milliseconds(seconds)
  seconds && seconds * 1000.0
end

def ratio(numerator, denominator)
  return nil if numerator.nil? || denominator.nil? || denominator.zero?

  numerator / denominator
end

program = TJIT::Examples.program(options.fetch(:program))
interpreter = TJIT::Interpreter.new
expected = interpreter.call(program, options.fetch(:n))

options.fetch(:warmup).times { interpreter.call(program, options.fetch(:n)) }

interpreter_result = nil
interpreter_seconds = measure do
  options.fetch(:iterations).times do
    interpreter_result = interpreter.call(program, options.fetch(:n))
  end
end
raise "interpreter result mismatch" unless interpreter_result == expected

jit_available = TJIT.jit_available?
compile_seconds = nil
jit_seconds = nil
jit_result = nil

if jit_available
  compiler = TJIT::NativeCompiler.new
  jitted = nil

  compile_seconds = measure { jitted = compiler.compile(program) }
  options.fetch(:warmup).times { jitted.call(options.fetch(:n)) }

  jit_seconds = measure do
    options.fetch(:iterations).times do
      jit_result = jitted.call(options.fetch(:n))
    end
  end
  raise "JIT result mismatch" unless jit_result == expected
end

interpreter_ms = milliseconds(interpreter_seconds)
compile_ms = milliseconds(compile_seconds)
jit_ms = milliseconds(jit_seconds)
jit_total_ms = jit_available ? compile_ms + jit_ms : nil
speedup_without_compile = ratio(interpreter_seconds, jit_seconds)
speedup_with_compile = ratio(interpreter_seconds, compile_seconds && jit_seconds ? compile_seconds + jit_seconds : nil)

if options.fetch(:csv)
  headers = %w[
    program n iterations warmup jit_available compile_ms interpreter_ms jit_ms
    jit_total_with_compile_ms speedup_without_compile speedup_with_compile result
  ]
  values = [
    program.name,
    options.fetch(:n),
    options.fetch(:iterations),
    options.fetch(:warmup),
    jit_available,
    compile_ms,
    interpreter_ms,
    jit_ms,
    jit_total_ms,
    speedup_without_compile,
    speedup_with_compile,
    expected
  ]

  puts CSV.generate_line(headers)
  puts CSV.generate_line(values)
else
  puts "program: #{program.name}"
  puts "n: #{options.fetch(:n)}"
  puts "iterations: #{options.fetch(:iterations)}"
  puts "warmup: #{options.fetch(:warmup)}"
  puts
  puts "compile_ms: #{compile_ms ? format("%.2f", compile_ms) : "n/a"}"
  puts "interpreter_ms: #{format("%.2f", interpreter_ms)}"
  puts "jit_ms: #{jit_ms ? format("%.2f", jit_ms) : "n/a"}"
  puts "jit_total_with_compile_ms: #{jit_total_ms ? format("%.2f", jit_total_ms) : "n/a"}"
  puts "speedup_without_compile: #{speedup_without_compile ? format("%.2fx", speedup_without_compile) : "n/a"}"
  puts "speedup_with_compile: #{speedup_with_compile ? format("%.2fx", speedup_with_compile) : "n/a"}"
  puts
  puts "result: #{expected}"
  puts "jit: unavailable on this platform" unless jit_available
end
