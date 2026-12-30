class ColorFormatConverter
  def initialize(hex:)
    @hex = hex.to_s.strip.delete_prefix("#").downcase
  end

  def call
    return { valid: false, error: "Expected 6-digit hex color (e.g. #ef4444)" } unless @hex.match?(/\A[0-9a-f]{6}\z/)

    r, g, b = @hex.scan(/../).map { |c| c.to_i(16) }
    rf = r / 255.0
    gf = g / 255.0
    bf = b / 255.0
    max = [ rf, gf, bf ].max
    min = [ rf, gf, bf ].min
    l = (max + min) / 2.0

    h, s = if max == min
             [ 0.0, 0.0 ]
    else
             d = max - min
             sat = l > 0.5 ? d / (2.0 - max - min) : d / (max + min)
             hue = case max
             when rf then ((gf - bf) / d) + (gf < bf ? 6 : 0)
             when gf then ((bf - rf) / d) + 2
             else ((rf - gf) / d) + 4
             end
             [ hue * 60.0, sat ]
    end

    {
      valid: true,
      hex: "##{@hex}",
      rgb: "rgb(#{r}, #{g}, #{b})",
      hsl: "hsl(#{h.round}, #{(s * 100).round}%, #{(l * 100).round}%)"
    }
  end
end
