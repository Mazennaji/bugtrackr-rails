require "date"

class WeekNumberCalculator
  def initialize(date_str: nil)
    @date_str = date_str.to_s.strip
  end

  def call
    date = @date_str.empty? ? Date.current : Date.iso8601(@date_str)
    {
      valid: true,
      date: date.iso8601,
      iso_week: date.cweek,
      iso_year: date.cwyear,
      day_of_year: date.yday,
      quarter: ((date.month - 1) / 3) + 1
    }
  rescue Date::Error
    { valid: false, error: "Expected YYYY-MM-DD format (e.g. 2027-01-02)" }
  end
end
