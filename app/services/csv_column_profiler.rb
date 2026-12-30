class CsvColumnProfiler
  def initialize(csv_text:)
    @csv_text = csv_text.to_s
  end

  def call
    lines = @csv_text.lines.map { |l| l.chomp("\r\n").chomp("\n") }.reject(&:empty?)
    return { valid: false, error: "CSV input is empty", profiles: [] } if lines.empty?

    headers = lines.first.split(",").map(&:strip)
    rows = lines.drop(1).map { |l| l.split(",").map(&:strip) }

    profiles = headers.each_with_index.map do |header, idx|
      values = rows.map { |r| r[idx].to_s }.reject(&:empty?)
      { column: header, non_empty: values.size, unique_count: values.uniq.size, sample: values.first }
    end

    { valid: true, row_count: rows.size, profiles: profiles }
  end
end
