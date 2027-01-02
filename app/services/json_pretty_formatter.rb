require "json"

class JsonPrettyFormatter
  def initialize(raw_json:, indent: 2)
    @raw_json = raw_json.to_s
    @indent = indent.to_i == 4 ? 4 : 2
  end

  def call
    return { valid: false, error: "JSON input is empty", output: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    formatted = JSON.pretty_generate(parsed, indent: " " * @indent)
    { valid: true, indent: @indent, output: formatted }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, output: "" }
  end
end
