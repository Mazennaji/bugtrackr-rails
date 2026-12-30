class RetryBackoffSimulator
  def initialize(base_seconds: 5, attempts: 5, max_seconds: 300)
    @base = [ base_seconds.to_i, 1 ].max
    @attempts = [ [ attempts.to_i, 1 ].max, 12 ].min
    @max = [ max_seconds.to_i, @base ].max
  end

  def call
    elapsed = 0
    schedule = (0...@attempts).map do |attempt|
      delay = [ @base * (2**attempt), @max ].min
      elapsed += delay
      { attempt: attempt + 1, delay_seconds: delay, cumulative_seconds: elapsed }
    end

    { base_seconds: @base, attempts: @attempts, max_seconds: @max, total_seconds: elapsed, schedule: schedule }
  end
end
