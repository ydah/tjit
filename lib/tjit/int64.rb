module TJIT
  module Int64
    MASK = (1 << 64) - 1
    SIGN = 1 << 63
    MIN = -(1 << 63)
    MAX = (1 << 63) - 1

    def self.wrap(value)
      value = Integer(value)
      value &= MASK
      value >= SIGN ? value - (1 << 64) : value
    end
  end
end
