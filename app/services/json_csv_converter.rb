require "json"

class JsonCsvConverter
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", csv: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a non-empty JSON array of objects", csv: "" } unless parsed.is_a?(Array) && parsed.first.is_a?(Hash)

    headers = parsed.flat_map(&:keys).uniq
    lines = [ headers.join(",") ]
    parsed.each do |row|
      lines << headers.map { |h| escape_cell(row[h]) }.join(",")
    end

    { valid: true, row_count: parsed.size, csv: lines.join("\n") }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, csv: "" }
  end

  private

  def escape_cell(val)
    str = val.to_s
    str.include?(",") || str.include?('"') ? "\"#{str.gsub('"', '""')}\"" : str
  end
end
