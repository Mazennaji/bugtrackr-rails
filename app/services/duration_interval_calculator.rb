require "time"

class DurationIntervalCalculator
  def initialize(start_at:, end_at:)
    @start_raw = start_at.to_s.strip
    @end_raw = end_at.to_s.strip
  end

  def call
    t1 = Time.parse(@start_raw)
    t2 = Time.parse(@end_raw)
    seconds = (t2 - t1).round(2)

    {
      valid: true,
      seconds: seconds,
      minutes: (seconds / 60.0).round(2),
      hours: (seconds / 3600.0).round(2),
      days: (seconds / 86_400.0).round(3)
    }
  rescue ArgumentError
    { valid: false, error: "Could not parse start or end timestamp" }
  end
end
