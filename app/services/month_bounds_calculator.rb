require "date"

class MonthBoundsCalculator
  def initialize(month_str: nil)
    @month_str = month_str.to_s.strip
  end

  def call
    first_day = if @month_str.match?(/\A\d{4}-\d{2}\z/)
                  Date.parse("#{@month_str}-01")
    else
                  Date.current.beginning_of_month
    end
    last_day = first_day.end_of_month
    biz_days = (first_day..last_day).count { |d| !d.saturday? && !d.sunday? }

    {
      valid: true,
      month: first_day.strftime("%Y-%m"),
      start_date: first_day.iso8601,
      end_date: last_day.iso8601,
      total_days: last_day.day,
      business_days: biz_days
    }
  rescue Date::Error
    { valid: false, error: "Expected YYYY-MM format (e.g. 2027-01)" }
  end
end
