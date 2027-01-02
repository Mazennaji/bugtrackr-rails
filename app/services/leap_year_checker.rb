require "date"

class LeapYearChecker
  def initialize(year: nil)
    @year_raw = year.to_s.strip
  end

  def call
    yr = @year_raw.empty? ? Date.current.year : Integer(@year_raw, 10)
    raise ArgumentError if yr < 1 || yr > 9999

    leap = Date.leap?(yr)
    next_leap = yr + 1
    next_leap += 1 until Date.leap?(next_leap)

    {
      valid: true,
      year: yr,
      leap_year: leap,
      days_in_year: leap ? 366 : 365,
      next_leap_year: next_leap
    }
  rescue ArgumentError
    { valid: false, error: "Expected a valid 4-digit year (1..9999)" }
  end
end
