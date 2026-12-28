require "json"

class JsonPayloadValidator
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "Input is empty", pretty: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    {
      valid: true,
      root_type: parsed.class.name,
      key_count: parsed.is_a?(Hash) ? parsed.keys.size : (parsed.is_a?(Array) ? parsed.size : 1),
      pretty: JSON.pretty_generate(parsed)
    }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, pretty: "" }
  end
end
