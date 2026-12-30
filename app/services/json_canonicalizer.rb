require "json"

class JsonCanonicalizer
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", canonical: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    sorted = sort_recursive(parsed)
    { valid: true, canonical: JSON.pretty_generate(sorted) }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, canonical: "" }
  end

  private

  def sort_recursive(obj)
    case obj
    when Hash
      obj.keys.sort.each_with_object({}) { |k, h| h[k] = sort_recursive(obj[k]) }
    when Array
      obj.map { |v| sort_recursive(v) }
    else
      obj
    end
  end
end
