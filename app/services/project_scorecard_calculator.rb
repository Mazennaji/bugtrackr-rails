class ProjectScorecardCalculator
  def initialize(project:)
    @project = project
  end

  def call
    sla = SlaEscalationAuditor.new(project: @project).call
    grooming = BacklogGroomingInspector.new(project: @project).call
    blockers = BlockerImpactAnalyzer.new(project: @project).call
    guard = DeploymentWindowGuard.new(project: @project).call

    sla_score = sla[:compliance_rate].to_f
    grooming_score = grooming[:readiness_pct].to_f
    blocker_score = blockers[:total_open].zero? ? 100.0 : ([ 100.0 - ((blockers[:blocked_count].to_f / blockers[:total_open]) * 100), 0.0 ].max).round(1)
    deploy_score = guard[:safe_to_deploy] ? 100.0 : (guard[:signal] == :yellow ? 70.0 : 35.0)

    overall = ((sla_score * 0.30) + (grooming_score * 0.25) + (blocker_score * 0.20) + (deploy_score * 0.25)).round(1)
    grade = case overall
    when 90..100 then "A"
    when 80...90 then "B"
    when 70...80 then "C"
    when 60...70 then "D"
    else "F"
    end

    {
      overall_score: overall,
      grade: grade,
      dimensions: [
        { name: "SLA Compliance", score: sla_score, weight: "30%" },
        { name: "Backlog Grooming", score: grooming_score, weight: "25%" },
        { name: "Unblocked Flow", score: blocker_score, weight: "20%" },
        { name: "Deploy Readiness", score: deploy_score, weight: "25%" }
      ]
    }
  end
end
