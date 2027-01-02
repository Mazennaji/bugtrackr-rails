class MillisecondDiffCalculator
  def initialize(start_ms:, end_ms:)
    @start_ms = start_ms.to_i
    @end_ms = end_ms.to_i
  end

  def call
    diff_ms = @end_ms - @start_ms
    {
      start_ms: @start_ms,
      end_ms: @end_ms,
      diff_ms: diff_ms,
      diff_seconds: (diff_ms / 1000.0).round(3),
      diff_minutes: (diff_ms / 60_000.0).round(3)
    }
  end
end
