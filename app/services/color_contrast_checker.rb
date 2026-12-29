class ColorContrastChecker
  def initialize(fg:, bg:)
    @fg = normalize_hex(fg)
    @bg = normalize_hex(bg)
  end

  def call
    return { valid: false, error: "Provide valid 6-digit hex colors (e.g. #ffffff and #0f172a)" } unless @fg && @bg

    l1 = relative_luminance(@fg)
    l2 = relative_luminance(@bg)
    ratio = (([ l1, l2 ].max + 0.05) / ([ l1, l2 ].min + 0.05)).round(2)

    {
      valid: true,
      fg: "##{@fg}",
      bg: "##{@bg}",
      ratio: ratio,
      aa_normal: ratio >= 4.5,
      aaa_normal: ratio >= 7.0,
      aa_large: ratio >= 3.0
    }
  end

  private

  def normalize_hex(hex)
    cleaned = hex.to_s.strip.delete_prefix("#").downcase
    return cleaned if cleaned.match?(/\A[0-9a-f]{6}\z/)

    nil
  end

  def relative_luminance(hex)
    rgb = hex.scan(/../).map { |c| c.to_i(16) / 255.0 }.map do |v|
      v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4
    end
    (0.2126 * rgb[0]) + (0.7152 * rgb[1]) + (0.0722 * rgb[2])
  end
end
