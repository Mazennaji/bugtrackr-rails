class ReleaseTimingAdvisor
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, now: Time.current)
    @project = project
    @now = now.utc
  end

  def call
    open_critical = @project.issues.includes(:column).reject { |i| done_column?(i.column) }.count { |i| i.priority == "critical" }
    is_weekend = @now.saturday? || @now.sunday?
    is_friday_late = @now.friday? && @now.hour >= 16

    reasons = []
    reasons << "#{open_critical} open critical issue(s)" if open_critical.positive?
    reasons << "Weekend release window (UTC)" if is_weekend
    reasons << "Late Friday window (>=16:00 UTC)" if is_friday_late

    verdict = if open_critical.positive?
                :hold
    elsif is_weekend || is_friday_late
                :caution
    else
                :safe
    end

    {
      verdict: verdict,
      open_critical: open_critical,
      checked_at: @now,
      reasons: reasons
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
