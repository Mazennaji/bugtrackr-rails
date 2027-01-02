require "securerandom"

class UuidV4GeneratorTool
  def initialize(count: 5, uppercase: false)
    @count = count.to_i.clamp(1, 25)
    @uppercase = uppercase
  end

  def call
    uuids = Array.new(@count) do
      val = SecureRandom.uuid
      @uppercase ? val.upcase : val
    end

    { count: @count, uppercase: @uppercase, uuids: uuids }
  end
end
