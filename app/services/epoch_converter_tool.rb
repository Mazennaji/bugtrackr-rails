require "time"

class EpochConverterTool
  def initialize(input:)
    @input = input.to_s.strip
  end

  def call
    time = parse_input(@input)
    {
      valid: true,
      epoch_seconds: time.to_i,
      epoch_millis: (time.to_f * 1000).round,
      utc_iso8601: time.utc.iso8601,
      rfc2822: time.utc.rfc2822
    }
  rescue ArgumentError
    { valid: false, error: "Could not parse timestamp or epoch value" }
  end

  private

  def parse_input(str)
    return Time.current if str.empty?
    return Time.at(str.to_i / 1000.0) if str.match?(/\A\d{13}\z/)
    return Time.at(str.to_i) if str.match?(/\A-?\d+\z/)

    Time.parse(str)
  end
end
