class HexColorConverter
  def initialize(hex:)
    @hex = hex.to_s.strip
  end

  def call
    clean = @hex.delete_prefix("#").downcase
    unless clean.match?(/\A[0-9a-f]{6}\z/)
      return { valid: false, error: "Expected 6-digit hex color (e.g. #3b82f6)" }
    end

    r, g, b = clean.scan(/../).map { |pair| pair.to_i(16) }
    luminance = (((0.2126 * r) + (0.7152 * g) + (0.0722 * b)) / 255.0).round(3)

    {
      valid: true,
      hex: "##{clean}",
      rgb: "rgb(#{r}, #{g}, #{b})",
      r: r,
      g: g,
      b: b,
      luminance: luminance
    }
  end
end
