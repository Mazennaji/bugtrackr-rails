require "json"

class JsonKeyRemapper
  def initialize(raw_json:, from_key:, to_key:)
    @raw_json = raw_json.to_s
    @from_key = from_key.to_s.strip
    @to_key = to_key.to_s.strip
  end

  def call
    return { valid: false, error: "JSON input is empty", output: "" } if @raw_json.strip.empty?
    return { valid: false, error: "Source and target keys are required", output: "" } if @from_key.empty? || @to_key.empty?

    parsed = JSON.parse(@raw_json)
    remapped = remap_node(parsed)
    { valid: true, output: JSON.pretty_generate(remapped) }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, output: "" }
  end

  private

  def remap_node(node)
    case node
    when Hash
      node.each_with_object({}) do |(k, v), out|
        out[k == @from_key ? @to_key : k] = v
      end
    when Array
      node.map { |item| item.is_a?(Hash) ? remap_node(item) : item }
    else
      node
    end
  end
end
