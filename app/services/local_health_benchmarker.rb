class LocalHealthBenchmarker
  def call
    probes = [
      [ "db_select_1", -> { ActiveRecord::Base.connection.select_value("SELECT 1") } ],
      [ "issues_count", -> { Issue.count } ],
      [ "users_count", -> { User.count } ],
      [ "teams_count", -> { Team.count } ]
    ]

    results = probes.map do |name, fn|
      t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      fn.call
      ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0) * 1000).round(3)
      { probe: name, ms: ms }
    end

    { probes: results, total_ms: results.sum { |r| r[:ms] }.round(3) }
  end
end
