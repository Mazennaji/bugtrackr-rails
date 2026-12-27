class HealthTrendBriefBuilder
  def initialize(project:)
    @project = project
  end

  def call
    momentum = ProjectMomentumCalculator.new(project: @project).call
    config = WorkspaceConfigChecker.new(project: @project).call
    scorecard = ProjectScorecardCalculator.new(project: @project).call

    markdown = <<~MD
      # Health & Trend Brief: #{@project.name}

      - **Scorecard Grade**: #{scorecard[:grade]} (#{scorecard[:overall_score]}/100)
      - **14d Momentum**: #{momentum[:trend].to_s.upcase} (#{momentum[:delta_pct]}%)
      - **Config Completeness**: #{config[:score_pct]}% (#{config[:passed_count]}/#{config[:total_checks]})
    MD

    {
      grade: scorecard[:grade],
      trend: momentum[:trend],
      config_pct: config[:score_pct],
      markdown: markdown
    }
  end
end
