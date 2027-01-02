require "json"

class JsonArraySorter
  def initialize(raw_json:, descending: false)
    @raw_json = raw_json.to_s
    @descending = descending
  end

  def call
    return { valid: false, error: "JSON input is empty", output: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a JSON array", output: "" } unless parsed.is_a?(Array)

    sorted = parsed.sort_by(&:to_s)
    sorted.reverse! if @descending

    { valid: true, count: sorted.size, output: JSON.pretty_generate(sorted) }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, output: "" }
  end
end
