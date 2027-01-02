require "json"

class JsonMinifierTool
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty", minified: "" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    minified = JSON.generate(parsed)
    orig_bytes = @raw_json.bytesize
    min_bytes = minified.bytesize
    saved_pct = orig_bytes.positive? ? (((orig_bytes - min_bytes).to_f / orig_bytes) * 100).round(1) : 0.0

    {
      valid: true,
      original_bytes: orig_bytes,
      minified_bytes: min_bytes,
      saved_percent: saved_pct,
      minified: minified
    }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, minified: "" }
  end
end
