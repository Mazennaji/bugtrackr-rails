require "date"

class CalendarQuarterCalculator
  def initialize(date_str: nil)
    @date_str = date_str.to_s.strip
  end

  def call
    date = @date_str.empty? ? Date.current : Date.parse(@date_str)
    quarter = ((date.month - 1) / 3) + 1
    {
      valid: true,
      date: date.iso8601,
      quarter: "Q#{quarter}",
      iso_week: date.cweek,
      day_of_year: date.yday,
      leap_year: date.leap?
    }
  rescue Date::Error
    { valid: false, error: "Invalid date format (expected YYYY-MM-DD)" }
  end
end
