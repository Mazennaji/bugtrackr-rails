require "json"

class JsonArrayDeduplicator
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", output: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a JSON array", output: "" } unless parsed.is_a?(Array)

    unique = parsed.uniq
    {
      valid: true,
      original_count: parsed.size,
      unique_count: unique.size,
      removed_count: parsed.size - unique.size,
      output: JSON.pretty_generate(unique)
    }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, output: "" }
  end
end
