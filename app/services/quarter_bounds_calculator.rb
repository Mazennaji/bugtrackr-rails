require "date"

class QuarterBoundsCalculator
  def initialize(quarter_str: nil)
    @quarter_str = quarter_str.to_s.strip.upcase
  end

  def call
    year, quarter = parse_quarter
    start_month = ((quarter - 1) * 3) + 1
    first_day = Date.new(year, start_month, 1)
    last_day = Date.new(year, start_month + 2, 1).end_of_month
    biz_days = (first_day..last_day).count { |d| !d.saturday? && !d.sunday? }

    {
      valid: true,
      quarter: "#{year}-Q#{quarter}",
      start_date: first_day.iso8601,
      end_date: last_day.iso8601,
      total_days: (last_day - first_day).to_i + 1,
      business_days: biz_days
    }
  rescue ArgumentError, Date::Error
    { valid: false, error: "Expected YYYY-Q1..Q4 format (e.g. 2027-Q1)" }
  end

  private

  def parse_quarter
    if @quarter_str.empty?
      today = Date.current
      return [ today.year, ((today.month - 1) / 3) + 1 ]
    end

    match = @quarter_str.match(/\A(\d{4})-Q([1-4])\z/)
    raise ArgumentError unless match

    [ match[1].to_i, match[2].to_i ]
  end
end
