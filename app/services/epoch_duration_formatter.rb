class EpochDurationFormatter
  def initialize(seconds:)
    @raw = seconds.to_s.strip
  end

  def call
    total = Integer(@raw, 10)
    raise ArgumentError if total.negative?

    days = total / 86_400
    rem = total % 86_400
    hours = rem / 3600
    rem %= 3600
    minutes = rem / 60
    secs = rem % 60

    parts = []
    parts << "#{days}d" if days.positive?
    parts << "#{hours}h" if hours.positive?
    parts << "#{minutes}m" if minutes.positive?
    parts << "#{secs}s" if secs.positive? || parts.empty?

    {
      valid: true,
      seconds: total,
      milliseconds: total * 1000,
      formatted: parts.join(" ")
    }
  rescue ArgumentError
    { valid: false, error: "Expected a non-negative integer number of seconds" }
  end
end
