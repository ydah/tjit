require "rbconfig"

module TJIT
  def self.jit_available?
    cpu = RbConfig::CONFIG.fetch("host_cpu").downcase
    os = RbConfig::CONFIG.fetch("host_os").downcase

    %w[x86_64 amd64].include?(cpu) && (os.include?("linux") || os.include?("darwin"))
  end
end

require_relative "tjit/version"
require_relative "tjit/int64"
require_relative "tjit/instruction"
require_relative "tjit/program"
require_relative "tjit/builder"
require_relative "tjit/interpreter"
require_relative "tjit/assembler"
require_relative "tjit/executable_memory"
require_relative "tjit/jitted_function"
require_relative "tjit/native_compiler"
require_relative "tjit/examples"
