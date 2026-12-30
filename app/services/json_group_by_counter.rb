require "json"

class JsonGroupByCounter
  def initialize(raw_json:, key:)
    @raw_json = raw_json.to_s
    @key = key.to_s.strip
  end

  def call
    return { valid: false, error: "JSON input is empty", counts: {} } if @raw_json.strip.empty?
    return { valid: false, error: "Key cannot be empty", counts: {} } if @key.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a JSON array", counts: {} } unless parsed.is_a?(Array)

    counts = Hash.new(0)
    parsed.each do |item|
      val = item.is_a?(Hash) && item.key?(@key) ? item[@key].to_s : "(missing)"
      counts[val] += 1
    end

    { valid: true, key: @key, counts: counts }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, counts: {} }
  end
end
