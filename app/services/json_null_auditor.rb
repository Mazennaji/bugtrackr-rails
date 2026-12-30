require "json"

class JsonNullAuditor
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    stats = { total_values: 0, null_count: 0, empty_string_count: 0 }
    walk(parsed, stats)
    stats.merge(valid: true)
  rescue JSON::ParserError => e
    { valid: false, error: e.message }
  end

  private

  def walk(node, stats)
    case node
    when Hash
      node.each_value { |v| walk(v, stats) }
    when Array
      node.each { |v| walk(v, stats) }
    else
      stats[:total_values] += 1
      stats[:null_count] += 1 if node.nil?
      stats[:empty_string_count] += 1 if node == ""
    end
  end
end
