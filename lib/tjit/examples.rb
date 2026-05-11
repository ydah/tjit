module TJIT
  module Examples
    NAMES = %w[sum_to_n factorial countdown].freeze

    def self.names
      NAMES
    end

    def self.program(name)
      case name.to_s
      when "sum_to_n"
        sum_to_n
      when "factorial"
        factorial
      when "countdown"
        countdown
      else
        raise ArgumentError, "unknown example program: #{name.inspect}"
      end
    end

    def self.sum_to_n
      Program.build(name: "sum_to_n", local_count: 3) do |b|
        b.push_i 1
        b.store 1

        b.push_i 0
        b.store 2

        b.label :loop
        b.load 1
        b.load 0
        b.le
        b.jz :done

        b.load 2
        b.load 1
        b.add
        b.store 2

        b.load 1
        b.push_i 1
        b.add
        b.store 1

        b.jmp :loop

        b.label :done
        b.load 2
        b.ret
      end
    end

    def self.factorial
      Program.build(name: "factorial", local_count: 3) do |b|
        b.push_i 1
        b.store 1

        b.push_i 1
        b.store 2

        b.label :loop
        b.load 1
        b.load 0
        b.le
        b.jz :done

        b.load 2
        b.load 1
        b.mul
        b.store 2

        b.load 1
        b.push_i 1
        b.add
        b.store 1

        b.jmp :loop

        b.label :done
        b.load 2
        b.ret
      end
    end

    def self.countdown
      Program.build(name: "countdown", local_count: 1) do |b|
        b.label :loop
        b.push_i 1
        b.load 0
        b.le
        b.jz :done

        b.load 0
        b.push_i 1
        b.sub
        b.store 0
        b.jmp :loop

        b.label :done
        b.push_i 0
        b.ret
      end
    end
  end
end
