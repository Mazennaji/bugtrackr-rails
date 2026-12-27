class ReadinessChecklistExporter
  def initialize(project:, team:, user:)
    @project = project
    @team = team
    @user = user
  end

  def call
    onboarding = OnboardingReadinessChecker.new(team: @team, project: @project, user: @user).call
    guard = DeploymentWindowGuard.new(project: @project).call
    scorecard = ProjectScorecardCalculator.new(project: @project).call

    markdown = <<~MD
      # Launch Readiness Packet: #{@project.name}

      - **Health Grade**: #{scorecard[:grade]} (#{scorecard[:overall_score]}/100)
      - **Deploy Signal**: #{guard[:signal].to_s.upcase}
      - **Workspace Onboarding**: #{onboarding[:progress_pct]}%

      ## Deploy Safety Checks
      #{guard[:checks].map { |c| "- [#{c[:passed] ? 'x' : ' '}] #{c[:name]} (#{c[:detail]})" }.join("\n")}
    MD

    {
      grade: scorecard[:grade],
      signal: guard[:signal],
      onboarding_pct: onboarding[:progress_pct],
      markdown: markdown
    }
  end
end
