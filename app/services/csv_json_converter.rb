require "json"

class CsvJsonConverter
  def initialize(csv_text:)
    @csv_text = csv_text.to_s
  end

  def call
    lines = @csv_text.lines.map { |l| l.chomp("\r\n").chomp("\n") }.reject(&:empty?)
    return { valid: false, error: "CSV input is empty", rows: [] } if lines.empty?

    headers = parse_line(lines.first)
    rows = lines.drop(1).map do |line|
      values = parse_line(line)
      headers.each_with_index.with_object({}) { |(h, idx), row| row[h] = values[idx] }
    end

    {
      valid: true,
      row_count: rows.size,
      headers: headers,
      json: JSON.pretty_generate(rows)
    }
  end

  private

  def parse_line(line)
    fields = []
    current = +""
    in_quotes = false

    line.each_char do |ch|
      if ch == '"'
        in_quotes = !in_quotes
      elsif ch == "," && !in_quotes
        fields << current.strip
        current = +""
      else
        current << ch
      end
    end
    fields << current.strip
  end
end
