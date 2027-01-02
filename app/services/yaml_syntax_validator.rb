require "yaml"

class YamlSyntaxValidator
  def initialize(raw_yaml:)
    @raw_yaml = raw_yaml.to_s
  end

  def call
    return { valid: false, error: "YAML input is empty" } if @raw_yaml.strip.empty?

    parsed = YAML.safe_load(@raw_yaml, permitted_classes: [ Date, Time ])
    top_keys = parsed.is_a?(Hash) ? parsed.keys.map(&:to_s) : []
    {
      valid: true,
      type: parsed.class.name,
      top_key_count: top_keys.size,
      top_keys: top_keys
    }
  rescue Psych::SyntaxError, Psych::DisallowedClass => e
    { valid: false, error: e.message }
  end
end
