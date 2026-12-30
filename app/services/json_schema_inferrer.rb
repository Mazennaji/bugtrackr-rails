require "json"

class JsonSchemaInferrer
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", schema: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    return { valid: false, error: "Expected a JSON object", schema: "" } unless parsed.is_a?(Hash)

    properties = parsed.transform_values { |v| { "type" => json_type(v) } }
    schema = {
      "$schema" => "http://json-schema.org/draft-07/schema#",
      "type" => "object",
      "required" => parsed.keys,
      "properties" => properties
    }
    { valid: true, property_count: properties.size, schema: JSON.pretty_generate(schema) }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, schema: "" }
  end

  private

  def json_type(val)
    case val
    when Integer then "integer"
    when Float then "number"
    when TrueClass, FalseClass then "boolean"
    when Array then "array"
    when Hash then "object"
    when NilClass then "null"
    else "string"
    end
  end
end
