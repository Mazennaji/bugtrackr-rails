class DbBenchmarkRunner
  def call
    queries = {
      "issues_count" => -> { Issue.count },
      "open_urgent_issues" => -> { Issue.where(priority: %w[high critical]).count },
      "recent_activities_10" => -> { Activity.recent.limit(10).pluck(:id) },
      "users_count" => -> { User.count }
    }

    timings = queries.map do |label, fn|
      t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      value = fn.call
      ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round(2)
      { query: label, result: value.is_a?(Array) ? value.size : value, ms: ms }
    end

    { timings: timings, total_ms: timings.sum { |t| t[:ms] }.round(2) }
  end
end
