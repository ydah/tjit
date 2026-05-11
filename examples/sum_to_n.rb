#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require "tjit"

n = Integer(ARGV.fetch(0, "100"))
program = TJIT::Examples.sum_to_n
result = TJIT::Interpreter.new.call(program, n)

puts result
