class RateLimitCalculator
  def initialize(requests:, window_seconds:)
    @requests = [ requests.to_i, 1 ].max
    @window_seconds = [ window_seconds.to_i, 1 ].max
  end

  def call
    rps = (@requests.to_f / @window_seconds).round(3)
    rpm = (rps * 60).round(1)
    daily = (rps * 86_400).round

    {
      requests: @requests,
      window_seconds: @window_seconds,
      requests_per_second: rps,
      requests_per_minute: rpm,
      daily_capacity: daily
    }
  end
end
