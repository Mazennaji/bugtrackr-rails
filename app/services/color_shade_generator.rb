class ColorShadeGenerator
  def initialize(hex:)
    @hex = hex.to_s.strip.delete_prefix("#").downcase
  end

  def call
    return { valid: false, error: "Expected 6-digit hex color (e.g. #ef4444)" } unless @hex.match?(/\A[0-9a-f]{6}\z/)

    r, g, b = @hex.scan(/../).map { |c| c.to_i(16) }
    {
      valid: true,
      base: "##{@hex}",
      tint_40: mix_rgb(r, g, b, 255, 0.4),
      tint_20: mix_rgb(r, g, b, 255, 0.2),
      shade_20: mix_rgb(r, g, b, 0, 0.2),
      shade_40: mix_rgb(r, g, b, 0, 0.4)
    }
  end

  private

  def mix_rgb(r, g, b, target, factor)
    nr = (r + ((target - r) * factor)).round.clamp(0, 255)
    ng = (g + ((target - g) * factor)).round.clamp(0, 255)
    nb = (b + ((target - b) * factor)).round.clamp(0, 255)
    format("#%02x%02x%02x", nr, ng, nb)
  end
end
