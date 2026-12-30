require "json"
require "yaml"

class JsonYamlConverter
  def initialize(json_text:)
    @json_text = json_text.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", yaml: "" } if @json_text.strip.empty?

    parsed = JSON.parse(@json_text)
    {
      valid: true,
      root_type: parsed.class.name,
      yaml: YAML.dump(parsed)
    }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, yaml: "" }
  end
end
