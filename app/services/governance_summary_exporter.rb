class GovernanceSummaryExporter
  def initialize(project:)
    @project = project
  end

  def call
    scorecard = ProjectScorecardCalculator.new(project: @project).call
    config = WorkspaceConfigChecker.new(project: @project).call
    sla = SlaEscalationAuditor.new(project: @project).call
    eta = ProjectCompletionEtaEstimator.new(project: @project).call

    markdown = <<~MD
      # Governance Summary: #{@project.name}

      - **Scorecard Grade**: #{scorecard[:grade]} (#{scorecard[:overall_score]}/100)
      - **Config Completeness**: #{config[:score_pct]}%
      - **SLA Compliance**: #{sla[:compliance_rate]}% (#{sla[:breached_count]} breached)
      - **Estimated Backlog ETA**: #{eta[:estimated_weeks] ? "#{eta[:estimated_weeks]} week(s)" : "N/A"}
    MD

    {
      grade: scorecard[:grade],
      config_pct: config[:score_pct],
      sla_rate: sla[:compliance_rate],
      markdown: markdown
    }
  end
end
