require "uri"

class QueryStringBuilder
  def initialize(base_url:, pairs_text:)
    @base_url = base_url.to_s.strip.chomp("?")
    @pairs_text = pairs_text.to_s
  end

  def call
    pairs = @pairs_text.lines.map(&:strip).reject(&:empty?).filter_map do |line|
      key, val = line.split("=", 2)
      next if key.nil? || key.strip.empty?

      [ key.strip, val.to_s.strip ]
    end

    encoded = URI.encode_www_form(pairs)
    full_url = encoded.empty? ? @base_url : "#{@base_url}?#{encoded}"
    { count: pairs.size, query_string: encoded, full_url: full_url }
  end
end
