require "json"

class JsonArrayPlucker
  def initialize(raw_json:, key:)
    @raw_json = raw_json.to_s
    @key = key.to_s.strip
  end

  def call
    return { valid: false, error: "JSON input is empty", values: [] } if @raw_json.strip.empty?
    return { valid: false, error: "Key cannot be empty", values: [] } if @key.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a JSON array", values: [] } unless parsed.is_a?(Array)

    values = parsed.filter_map { |item| item.is_a?(Hash) && item.key?(@key) ? item[@key] : nil }
    { valid: true, key: @key, count: values.size, values: values, json: JSON.pretty_generate(values) }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, values: [] }
  end
end
