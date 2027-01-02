class CsvHeaderInspector
  def initialize(csv_text:)
    @csv_text = csv_text.to_s
  end

  def call
    return { valid: false, error: "CSV input is empty" } if @csv_text.strip.empty?

    rows = @csv_text.lines.map(&:strip).reject(&:empty?)
    headers = split_csv_line(rows.first).map(&:strip)
    duplicates = headers.tally.select { |_, count| count > 1 }.keys

    {
      valid: true,
      column_count: headers.size,
      row_count: rows.size,
      headers: headers,
      duplicate_headers: duplicates
    }
  end

  private

  def split_csv_line(line)
    line.to_s.split(",").map { |cell| cell.gsub(/\A"|"\z/, "") }
  end
end
