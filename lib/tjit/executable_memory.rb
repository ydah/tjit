require "fiddle"
require "rbconfig"
require "etc"

module TJIT
  class ExecutableMemory
    class Error < StandardError; end

    PROT_READ = 0x1
    PROT_WRITE = 0x2
    PROT_EXEC = 0x4
    MAP_PRIVATE = 0x02
    MAP_ANON_DARWIN = 0x1000
    MAP_ANON_LINUX = 0x20

    LIBC = Fiddle::Handle::DEFAULT
    MMAP = Fiddle::Function.new(
      LIBC["mmap"],
      [Fiddle::TYPE_VOIDP, Fiddle::TYPE_SIZE_T, Fiddle::TYPE_INT, Fiddle::TYPE_INT, Fiddle::TYPE_INT, Fiddle::TYPE_LONG],
      Fiddle::TYPE_VOIDP
    )
    MPROTECT = Fiddle::Function.new(
      LIBC["mprotect"],
      [Fiddle::TYPE_VOIDP, Fiddle::TYPE_SIZE_T, Fiddle::TYPE_INT],
      Fiddle::TYPE_INT
    )
    MUNMAP = Fiddle::Function.new(
      LIBC["munmap"],
      [Fiddle::TYPE_VOIDP, Fiddle::TYPE_SIZE_T],
      Fiddle::TYPE_INT
    )

    attr_reader :size

    def self.allocate(bytes)
      new(bytes)
    end

    def initialize(bytes)
      bytes = String(bytes).b
      raise ArgumentError, "executable memory size must be greater than zero" if bytes.empty?

      @size = page_align(bytes.bytesize)
      @address = mmap(@size)
      @pointer = Fiddle::Pointer.new(@address)
      @freed = false

      @pointer[0, bytes.bytesize] = bytes
      protect!(PROT_READ | PROT_EXEC)
      ObjectSpace.define_finalizer(self, self.class.finalizer(@address, @size))
    end

    def pointer
      raise Error, "memory already freed" if @freed

      @pointer
    end

    def free
      return if @freed

      result = MUNMAP.call(@pointer, @size)
      raise Error, "munmap failed: errno=#{Fiddle.last_error}" unless result.zero?

      @freed = true
      ObjectSpace.undefine_finalizer(self)
      nil
    end

    def self.finalizer(address, size)
      proc do
        MUNMAP.call(Fiddle::Pointer.new(address), size)
      rescue StandardError
        nil
      end
    end

    private

    def mmap(size)
      flags = MAP_PRIVATE | map_anonymous
      address = MMAP.call(0, size, PROT_READ | PROT_WRITE, flags, -1, 0)
      failed_address = Fiddle::SIZEOF_VOIDP == 8 ? 0xffff_ffff_ffff_ffff : 0xffff_ffff
      if address == -1 || address == failed_address
        raise Error, "mmap failed: errno=#{Fiddle.last_error}"
      end

      address
    end

    def protect!(protection)
      result = MPROTECT.call(@pointer, @size, protection)
      raise Error, "mprotect failed: errno=#{Fiddle.last_error}" unless result.zero?
    end

    def page_align(size)
      page_size = Etc.sysconf(Etc::SC_PAGE_SIZE)
      ((size + page_size - 1) / page_size) * page_size
    end

    def map_anonymous
      os = RbConfig::CONFIG.fetch("host_os").downcase
      os.include?("darwin") ? MAP_ANON_DARWIN : MAP_ANON_LINUX
    end
  end
end
