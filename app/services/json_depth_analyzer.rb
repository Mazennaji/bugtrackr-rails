require "json"

class JsonDepthAnalyzer
  def initialize(raw_json:)
    @raw_json = raw_json.to_s
  end

  def call
    return { valid: false, error: "JSON input is empty" } if @raw_json.strip.empty?

    parsed = JSON.parse(@raw_json)
    stats = { max_depth: 0, keys: 0, arrays: 0 }
    walk(parsed, 1, stats)
    { valid: true, **stats }
  rescue JSON::ParserError => e
    { valid: false, error: e.message }
  end

  private

  def walk(node, depth, stats)
    stats[:max_depth] = [ stats[:max_depth], depth ].max
    case node
    when Hash
      stats[:keys] += node.size
      node.each_value { |v| walk(v, depth + 1, stats) }
    when Array
      stats[:arrays] += 1
      node.each { |item| walk(item, depth + 1, stats) }
    end
  end
end
