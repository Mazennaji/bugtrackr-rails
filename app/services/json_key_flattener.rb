require "json"

class JsonKeyFlattener
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", entries: {} } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    entries = flatten(parsed)
    { valid: true, key_count: entries.size, entries: entries }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, entries: {} }
  end

  private

  def flatten(obj, prefix = nil, out = {})
    case obj
    when Hash
      obj.each { |k, v| flatten(v, prefix ? "#{prefix}.#{k}" : k.to_s, out) }
    when Array
      obj.each_with_index { |v, i| flatten(v, "#{prefix}[#{i}]", out) }
    else
      out[prefix || "$"] = obj
    end
    out
  end
end
