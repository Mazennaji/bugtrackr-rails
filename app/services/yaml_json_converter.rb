require "yaml"
require "json"

class YamlJsonConverter
  def initialize(yaml_text:)
    @yaml_text = yaml_text.to_s
  end

  def call
    return { valid: false, error: "YAML input is empty", json: "" } if @yaml_text.strip.empty?

    parsed = YAML.safe_load(@yaml_text, permitted_classes: [ Date, Time ])
    {
      valid: true,
      root_type: parsed.class.name,
      json: JSON.pretty_generate(parsed)
    }
  rescue Psych::SyntaxError, Psych::DisallowedClass => e
    { valid: false, error: e.message, json: "" }
  end
end
