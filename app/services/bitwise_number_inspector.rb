class BitwiseNumberInspector
  def initialize(input:)
    @raw = input.to_s.strip
  end

  def call
    return { valid: false, error: "Input cannot be empty" } if @raw.empty?

    num = if @raw.start_with?("0x", "0X")
            Integer(@raw, 16)
    elsif @raw.start_with?("0b", "0B")
            Integer(@raw, 2)
    else
            Integer(@raw, 10)
    end

    {
      valid: true,
      decimal: num,
      hex: "0x#{num.to_s(16).upcase}",
      binary: "0b#{num.to_s(2)}",
      octal: "0o#{num.to_s(8)}",
      bit_length: num.bit_length
    }
  rescue ArgumentError
    { valid: false, error: "Expected decimal, 0x hex, or 0b binary integer" }
  end
end
