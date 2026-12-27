class LabelContrastAuditor
  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.order(:name).to_a
    audited = labels.map do |label|
      lum = relative_luminance(label.color)
      low_contrast = lum < 0.08 || lum > 0.85
      {
        label: label,
        luminance: lum.round(3),
        low_contrast: low_contrast
      }
    end

    {
      total_labels: audited.size,
      flagged_count: audited.count { |a| a[:low_contrast] },
      audited: audited
    }
  end

  private

  def relative_luminance(hex)
    cleaned = hex.to_s.delete("#")
    return 0.5 unless cleaned.match?(/\A[0-9a-fA-F]{6}\z/)

    r, g, b = cleaned.scan(/../).map { |c| c.to_i(16) / 255.0 }
    (0.2126 * r) + (0.7152 * g) + (0.0722 * b)
  end
end
