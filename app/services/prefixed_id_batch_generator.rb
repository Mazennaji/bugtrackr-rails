require "securerandom"

class PrefixedIdBatchGenerator
  def initialize(prefix: "iss", count: 5)
    cleaned = prefix.to_s.strip.gsub(/[^a-zA-Z0-9_-]/, "")
    @prefix = cleaned.empty? ? "id" : cleaned
    @count = [ [ count.to_i, 1 ].max, 25 ].min
  end

  def call
    ids = Array.new(@count) { "#{@prefix}_#{SecureRandom.hex(8)}" }
    { prefix: @prefix, count: ids.size, ids: ids }
  end
end
