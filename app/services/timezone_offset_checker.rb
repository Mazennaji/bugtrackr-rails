class TimezoneOffsetChecker
  def initialize(zone_name: "UTC")
    @zone_name = zone_name.to_s.strip.presence || "UTC"
  end

  def call
    tz = ActiveSupport::TimeZone[@zone_name]
    return { valid: false, error: "Unknown time zone: #{@zone_name}" } unless tz

    now = tz.now
    {
      valid: true,
      zone: tz.name,
      formatted_offset: now.formatted_offset,
      dst: now.dst?,
      iso8601: now.iso8601
    }
  end
end
