class CsvBuilder
  def self.generate(headers:, rows:)
    lines = [ format_row(headers) ]
    rows.each { |row| lines << format_row(row) }
    "#{lines.join("\n")}\n"
  end

  def self.format_row(values)
    values.map { |v| escape_cell(v) }.join(",")
  end

  def self.escape_cell(value)
    str = value.nil? ? "" : value.to_s
    if str.include?(",") || str.include?("\"") || str.include?("\n") || str.include?("\r")
      "\"#{str.gsub('"', '""')}\""
    else
      str
    end
  end
end
