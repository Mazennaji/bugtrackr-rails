require "securerandom"

class IdentifierGeneratorTool
  def initialize(count: 5)
    @count = [ [ count.to_i, 1 ].max, 20 ].min
  end

  def call
    {
      uuids: Array.new(@count) { SecureRandom.uuid },
      api_keys: Array.new(@count) { "btk_live_#{SecureRandom.hex(16)}" },
      hex_tokens: Array.new(@count) { SecureRandom.hex(20) }
    }
  end
end
