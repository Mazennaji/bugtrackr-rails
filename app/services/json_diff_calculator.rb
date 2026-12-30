require "json"

class JsonDiffCalculator
  def initialize(left_json:, right_json:)
    @left_json = left_json.to_s
    @right_json = right_json.to_s
  end

  def call
    left = JSON.parse(@left_json)
    right = JSON.parse(@right_json)
    return { valid: false, error: "Both inputs must be JSON objects", changes: [] } unless left.is_a?(Hash) && right.is_a?(Hash)

    keys = (left.keys + right.keys).uniq.sort
    changes = keys.filter_map do |k|
      if !left.key?(k)
        { key: k, status: "added", before: nil, after: right[k] }
      elsif !right.key?(k)
        { key: k, status: "removed", before: left[k], after: nil }
      elsif left[k] != right[k]
        { key: k, status: "changed", before: left[k], after: right[k] }
      end
    end

    { valid: true, change_count: changes.size, changes: changes }
  rescue JSON::ParserError => e
    { valid: false, error: e.message, changes: [] }
  end
end
