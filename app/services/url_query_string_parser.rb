require "uri"

class UrlQueryStringParser
  def initialize(raw_query:)
    @raw_query = raw_query.to_s.strip.delete_prefix("?")
  end

  def call
    return { valid: false, error: "Query string is empty", pairs: [], normalized: "" } if @raw_query.empty?

    pairs = URI.decode_www_form(@raw_query).sort_by(&:first)
    normalized = URI.encode_www_form(pairs)
    {
      valid: true,
      param_count: pairs.size,
      pairs: pairs.map { |k, v| { key: k, value: v } },
      normalized: normalized
    }
  rescue ArgumentError => e
    { valid: false, error: e.message, pairs: [], normalized: "" }
  end
end
