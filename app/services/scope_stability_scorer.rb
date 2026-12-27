class ScopeStabilityScorer
  def initialize(project:)
    @project = project
  end

  def call
    sprints = @project.sprints.order(created_at: :desc).limit(6).to_a
    rows = sprints.map do |sprint|
      creep = ScopeCreepAnalyzer.new(project: @project, sprint: sprint).call
      stability = ([ 100.0 - creep[:scope_creep_pct], 0.0 ].max).round(1)
      {
        sprint: sprint,
        total_issues: creep[:total_issues],
        added_count: creep[:added_count],
        stability_score: stability
      }
    end

    avg_stability = rows.empty? ? 100.0 : (rows.sum { |r| r[:stability_score] } / rows.size).round(1)

    {
      sprint_count: rows.size,
      avg_stability_score: avg_stability,
      rows: rows
    }
  end
end
