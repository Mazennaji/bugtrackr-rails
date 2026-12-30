class BusinessHoursEstimator
  def initialize(sla_hours: 16, start_date: Date.current)
    @sla_hours = [ sla_hours.to_i, 1 ].max
    @start_date = start_date.to_date
  end

  def call
    business_days = (@sla_hours / 8.0).ceil
    cursor = @start_date
    remaining = business_days

    while remaining.positive?
      cursor += 1.day
      remaining -= 1 unless cursor.saturday? || cursor.sunday?
    end

    {
      sla_hours: @sla_hours,
      business_days: business_days,
      start_date: @start_date.iso8601,
      target_date: cursor.iso8601
    }
  end
end
