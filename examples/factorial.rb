#!/usr/bin/env ruby
# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require "tjit"

n = Integer(ARGV.fetch(0, "5"))
program = TJIT::Examples.factorial
result = TJIT::Interpreter.new.call(program, n)

puts result
