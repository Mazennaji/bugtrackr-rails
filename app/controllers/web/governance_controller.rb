class Web::GovernanceController < Web::BaseController
  def delivery_pulse
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 90) : 30
    @pulse = EngineeringPulseCalculator.new(project: current_project, days_window: @days).call
  end

  def okrs
    return unless current_project

    @okr_report = OkrProgressTracker.new(project: current_project).call
  end

  def complexity
    return unless current_project

    @complexity = ComplexityEstimator.new(project: current_project).call
  end

  def split_epic
    return redirect_to web_complexity_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    spawned = ComplexityEstimator.new(project: current_project).split_subtasks!(issue, actor: current_user)
    if spawned.any?
      redirect_to web_complexity_path, notice: "Split #{spawned.size} open subtasks from ##{issue.id} into linked child issues!"
    else
      redirect_to web_complexity_path, alert: "Issue ##{issue.id} has no unchecked subtasks to split."
    end
  end

  def handoff
    return unless current_project

    @hours = params[:hours].present? ? params[:hours].to_i.clamp(4, 72) : 16
    @handoff = ShiftHandoffBuilder.new(project: current_project, hours_window: @hours).call
  end

  def download_handoff
    return redirect_to web_handoff_path, alert: "Select a project first." unless current_project

    hours = params[:hours].present? ? params[:hours].to_i.clamp(4, 72) : 16
    pack = ShiftHandoffBuilder.new(project: current_project, hours_window: hours).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-handoff-#{hours}h.md",
              type: "text/markdown; charset=utf-8"
  end

  def api_console
    @ttl = params[:ttl].present? ? params[:ttl].to_i : 24
    @api_pack = ApiSnippetGenerator.new(
      user: current_user,
      team: current_team,
      project: current_project,
      base_url: request.base_url,
      ttl_hours: @ttl
    ).call
  end

  SAMPLE_MARKDOWN_SPEC = <<~MD.freeze
    ## Authentication Rollout
    - [ ] Enforce session rotation on password change [critical] #Security
      - [ ] Rotate session identifier
      - [ ] Add integration test coverage
    - [ ] Polish mobile login spacing [low] #UI/UX
      - [x] Audit viewport breakpoints
      - [ ] Verify light theme contrast
  MD

  def markdown_import
    return unless current_project

    @columns = current_project.columns.order(:position).to_a
    @sprints = current_project.sprints.where.not(status: "completed").order(created_at: :desc).to_a
    @markdown_input = params[:markdown_text].presence || SAMPLE_MARKDOWN_SPEC
    @preview_items = MarkdownChecklistImporter.new(project: current_project, markdown_text: @markdown_input).parse
  end

  def run_markdown_import
    return redirect_to web_markdown_import_path, alert: "Select a project first." unless current_project

    column = current_project.columns.find(params[:column_id])
    sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    created = MarkdownChecklistImporter.new(project: current_project, markdown_text: params[:markdown_text])
                                       .import!(column: column, actor: current_user, sprint: sprint)

    if created.any?
      redirect_to web_board_path, notice: "Imported #{created.size} issues with nested checklists from Markdown!"
    else
      redirect_to web_markdown_import_path, alert: "No valid Markdown bullet tasks (- [ ] ...) found to import."
    end
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_markdown_import_path, alert: e.message
  end

  def questions
    return unless current_project

    @radar = QuestionRadarScanner.new(project: current_project, current_user: current_user).call
  end

  def reply_question
    return redirect_to web_questions_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:issue_id])
    body = params[:body].to_s.strip
    return redirect_to web_questions_path, alert: "Reply body cannot be empty." if body.blank?

    comment = issue.comments.create!(user: current_user, body: body)
    issue.record_activity!(user: current_user, action: "commented", metadata: { quick_reply: true })
    NotifyMentionsJob.perform_later(comment.id)
    redirect_to web_questions_path, notice: "Posted reply on Issue ##{issue.id}!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_questions_path, alert: e.message
  end

  def cleanup
    @cleanup = WorkspaceCleanupAssistant.new(
      project: current_project,
      team: current_team,
      user: current_user
    ).call
  end

  def run_cleanup
    removed = WorkspaceCleanupAssistant.new(
      project: current_project,
      team: current_team,
      user: current_user
    ).execute!(params[:category])
    redirect_to web_cleanup_path, notice: "Cleaned up #{removed} stale record(s)."
  end

  def release_gate
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = params[:sprint_id].present? ? @sprints.find { |s| s.id == params[:sprint_id].to_i } : nil
    @gate = ReleaseGateAuditor.new(project: current_project, sprint: @sprint).call
  end

  def download_release_gate
    return redirect_to web_release_gate_path, alert: "Select a project first." unless current_project

    sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    gate = ReleaseGateAuditor.new(project: current_project, sprint: sprint).call
    send_data gate[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-release-gate.md",
              type: "text/markdown; charset=utf-8"
  end

  def daily_planner
    @planner = DailyFocusPlanner.new(user: current_user).call
  end

  def recurring
    return unless current_project

    @team_users = current_team ? current_team.users.order(:name).to_a : []
    @recurring = RecurringTemplateRunner.new(project: current_project).call
  end

  def spawn_recurring
    return redirect_to web_recurring_path, alert: "Select a project first." unless current_project

    template = current_project.issue_templates.find(params[:template_id])
    column = current_project.columns.find(params[:column_id])
    sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    assignee = params[:assignee_id].present? && current_team ? current_team.users.find_by(id: params[:assignee_id]) : nil

    created = RecurringTemplateRunner.new(project: current_project).spawn_from_template!(
      template: template,
      column: column,
      actor: current_user,
      cadence: params[:cadence],
      sprint: sprint,
      count: params[:count],
      assignee: assignee
    )
    redirect_to web_recurring_path, notice: "Spawned #{created.size} #{params[:cadence]} issue(s) from '#{template.name}'!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_recurring_path, alert: e.message
  end

  def onboarding
    @onboarding = OnboardingReadinessChecker.new(
      team: current_team,
      project: current_project,
      user: current_user
    ).call
  end

  def sla_monitor
    return unless current_project

    @sla = SlaEscalationAuditor.new(project: current_project).call
  end

  def escalate_sla
    return redirect_to web_sla_monitor_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    new_priority = SlaEscalationAuditor.new(project: current_project).escalate!(issue, actor: current_user)
    redirect_to web_sla_monitor_path, notice: "Escalated Issue ##{issue.id} to #{new_priority} priority."
  end

  def capacity
    return unless current_project

    @wip_limit = params[:wip_limit].present? ? params[:wip_limit].to_i.clamp(1, 25) : 5
    @capacity = TeamCapacityPlanner.new(project: current_project, team: current_team, wip_limit: @wip_limit).call
  end

  def changelog_builder
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = params[:sprint_id].present? ? @sprints.find { |s| s.id == params[:sprint_id].to_i } : nil
    @days = params[:days].present? ? params[:days].to_i.clamp(1, 365) : 30
    @changelog = ChangelogGenerator.new(project: current_project, sprint: @sprint, days_window: @days).call
  end

  def download_changelog_builder
    return redirect_to web_changelog_builder_path, alert: "Select a project first." unless current_project

    sprint = params[:sprint_id].present? ? current_project.sprints.find_by(id: params[:sprint_id]) : nil
    days = params[:days].present? ? params[:days].to_i.clamp(1, 365) : 30
    pack = ChangelogGenerator.new(project: current_project, sprint: sprint, days_window: days).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-changelog.md",
              type: "text/markdown; charset=utf-8"
  end

  def retro_actions
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(1, 180) : 30
    @columns = current_project.columns.order(:position).to_a
    @retro = RetroActionExtractor.new(project: current_project, days_window: @days).call
  end

  def promote_retro_action
    return redirect_to web_retro_actions_path, alert: "Select a project first." unless current_project

    column = current_project.columns.find_by(id: params[:column_id]) || current_project.columns.order(:position).first
    return redirect_to web_retro_actions_path, alert: "Create a board column first." unless column

    source = params[:source_issue_id].present? ? current_project.issues.find_by(id: params[:source_issue_id]) : nil
    issue = RetroActionExtractor.new(project: current_project).promote_to_issue!(
      title: params[:title],
      column: column,
      actor: current_user,
      source_issue: source
    )
    redirect_to web_retro_actions_path, notice: "Promoted action item to Issue ##{issue.id}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_retro_actions_path, alert: e.message
  end

  def blocker_audit
    return unless current_project

    @audit = BlockerImpactAnalyzer.new(project: current_project).call
  end

  def scope_creep
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = params[:sprint_id].present? ? @sprints.find { |s| s.id == params[:sprint_id].to_i } : nil
    @creep = ScopeCreepAnalyzer.new(project: current_project, sprint: @sprint).call
  end

  def label_audit
    return unless current_project

    @taxonomy = LabelTaxonomyAuditor.new(project: current_project).call
  end

  def escalation_radar
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(1, 90) : 14
    @radar = EscalationRadarScanner.new(project: current_project, days_window: @days).call
  end

  def bump_escalation_radar
    return redirect_to web_escalation_radar_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    EscalationRadarScanner.new(project: current_project).bump_to_critical!(issue, actor: current_user)
    redirect_to web_escalation_radar_path, notice: "Bumped Issue ##{issue.id} to critical priority."
  end

  def grooming
    return unless current_project

    @grooming = BacklogGroomingInspector.new(project: current_project).call
  end

  def sprint_rollover
    return unless current_project

    source = params[:source_sprint_id].present? ? current_project.sprints.find_by(id: params[:source_sprint_id]) : nil
    @rollover = SprintRolloverPlanner.new(project: current_project, source_sprint: source).call
  end

  def execute_sprint_rollover
    return redirect_to web_sprint_rollover_path, alert: "Select a project first." unless current_project

    source = params[:source_sprint_id].present? ? current_project.sprints.find_by(id: params[:source_sprint_id]) : nil
    target = params[:target_sprint_id].present? ? current_project.sprints.find_by(id: params[:target_sprint_id]) : nil
    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)

    if issue_ids.empty?
      return redirect_to web_sprint_rollover_path(source_sprint_id: source&.id), alert: "Select at least one issue to roll over."
    end

    moved = SprintRolloverPlanner.new(project: current_project, source_sprint: source).rollover!(
      issue_ids: issue_ids,
      target_sprint: target,
      actor: current_user
    )
    redirect_to web_sprint_rollover_path(source_sprint_id: source&.id), notice: "Rolled over #{moved} issue(s)."
  end

  def dormant_issues
    return unless current_project

    @stale_days = params[:stale_days].present? ? params[:stale_days].to_i.clamp(3, 180) : 14
    @dormant = DormantIssueDetector.new(project: current_project, stale_days: @stale_days).call
  end

  def nudge_dormant_issue
    return redirect_to web_dormant_issues_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    DormantIssueDetector.new(project: current_project).nudge!(issue, actor: current_user)
    redirect_to web_dormant_issues_path, notice: "Posted dormancy check on Issue ##{issue.id}."
  end

  def archive_dormant_issue
    return redirect_to web_dormant_issues_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    if DormantIssueDetector.new(project: current_project).archive!(issue, actor: current_user)
      redirect_to web_dormant_issues_path, notice: "Archived Issue ##{issue.id} to Done."
    else
      redirect_to web_dormant_issues_path, alert: "No Done column found in this project."
    end
  end

  def deploy_guard
    return unless current_project

    @guard = DeploymentWindowGuard.new(project: current_project).call
  end

  def kudos
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    @kudos = ContributorKudosCalculator.new(project: current_project, days_window: @days).call
  end

  def template_audit
    return unless current_project

    @audit = TemplateAdoptionAuditor.new(project: current_project).call
  end

  def scorecard
    return unless current_project

    @scorecard = ProjectScorecardCalculator.new(project: current_project).call
  end

  def duplicate_finder
    return unless current_project

    @threshold = params[:threshold].present? ? params[:threshold].to_f.clamp(0.2, 0.95) : 0.45
    @duplicates = DuplicateIssueScanner.new(project: current_project, threshold: @threshold).call
  end

  def after_hours
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 90) : 14
    @after_hours = AfterHoursActivityAnalyzer.new(project: current_project, days_window: @days).call
  end

  def unassigned_urgent
    return unless current_project

    @urgent = UnassignedUrgentQueue.new(project: current_project).call
  end

  def claim_unassigned_urgent
    return redirect_to web_unassigned_urgent_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    UnassignedUrgentQueue.new(project: current_project).claim!(issue, actor: current_user)
    redirect_to web_unassigned_urgent_path, notice: "Claimed Issue ##{issue.id}."
  end

  def hotspots
    return unless current_project

    @min_comments = params[:min_comments].present? ? params[:min_comments].to_i.clamp(1, 50) : 3
    @hotspots = DiscussionHotspotAnalyzer.new(project: current_project, min_comments: @min_comments).call
  end

  def issue_splitter
    return unless current_project

    @splitter = IssueSplitterService.new(project: current_project).call
  end

  def clone_companion_issue
    return redirect_to web_issue_splitter_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    companion = IssueSplitterService.new(project: current_project).spawn_companion!(issue, suffix: params[:suffix], actor: current_user)
    redirect_to web_issue_splitter_path, notice: "Created companion Issue ##{companion.id}: #{companion.title}"
  end

  def milestone_summary
    return unless current_project

    @milestones = MilestoneSummaryBuilder.new(project: current_project).call
  end

  def storage_audit
    return unless current_project

    @storage = StorageQuotaAuditor.new(project: current_project).call
  end

  def velocity_band
    return unless current_project

    @band = VelocityBandCalculator.new(project: current_project).call
  end

  def priority_skew
    return unless current_project

    @skew = PrioritySkewAnalyzer.new(project: current_project).call
  end

  def commitment_ratio
    return unless current_project

    @commitment = CommitmentRatioCalculator.new(project: current_project).call
  end

  def silo_detector
    return unless current_project

    @silos = KnowledgeSiloDetector.new(project: current_project).call
  end

  def overdue_digest
    return unless current_project

    @digest = OverdueDigestBuilder.new(project: current_project).call
  end

  def download_overdue_digest
    return redirect_to web_overdue_digest_path, alert: "Select a project first." unless current_project

    pack = OverdueDigestBuilder.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-overdue-digest.md",
              type: "text/markdown; charset=utf-8"
  end

  def bulk_priority
    return unless current_project

    @bulk = BulkPriorityUpdater.new(project: current_project).call
  end

  def apply_bulk_priority
    return redirect_to web_bulk_priority_path, alert: "Select a project first." unless current_project

    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    priority = params[:priority].to_s
    if issue_ids.empty? || !Issue::PRIORITIES.include?(priority)
      return redirect_to web_bulk_priority_path, alert: "Select at least one issue and a valid priority."
    end

    count = BulkPriorityUpdater.new(project: current_project).apply!(issue_ids: issue_ids, priority: priority, actor: current_user)
    redirect_to web_bulk_priority_path, notice: "Updated priority to #{priority} on #{count} issue(s)."
  end

  def activity_pulse
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 90) : 30
    @pulse = ActivityPulseSummarizer.new(project: current_project, days_window: @days).call
  end

  def watcher_audit
    return unless current_project

    @watchers = WatcherEngagementAuditor.new(project: current_project).call
  end

  def weekend_risk
    return unless current_project

    @timing = ReleaseTimingAdvisor.new(project: current_project).call
  end

  def acceptance_audit
    return unless current_project

    @acceptance = AcceptanceCriteriaAuditor.new(project: current_project).call
  end

  def load_balance
    return unless current_project

    @balance = LoadBalanceCalculator.new(project: current_project, team: current_team).call
  end

  def subtask_progress
    return unless current_project

    @subtasks = SubtaskProgressTracker.new(project: current_project).call
  end

  def response_sla
    return unless current_project

    @sla_hours = params[:sla_hours].present? ? params[:sla_hours].to_i.clamp(1, 168) : 24
    @responses = CommentResponseAuditor.new(project: current_project, sla_hours: @sla_hours).call
  end

  def orphan_finder
    return unless current_project

    @orphans = OrphanedWorkFinder.new(project: current_project).call
  end

  def assign_orphan_active_sprint
    return redirect_to web_orphan_finder_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    if OrphanedWorkFinder.new(project: current_project).assign_to_active_sprint!(issue, actor: current_user)
      redirect_to web_orphan_finder_path, notice: "Assigned Issue ##{issue.id} to active sprint."
    else
      redirect_to web_orphan_finder_path, alert: "Start an active sprint first."
    end
  end

  def json_backup
    return unless current_project

    @backup = ProjectJsonBackupExporter.new(project: current_project).call
  end

  def download_json_backup
    return redirect_to web_json_backup_path, alert: "Select a project first." unless current_project

    pack = ProjectJsonBackupExporter.new(project: current_project).call
    send_data pack[:json],
              filename: "#{current_project.name.parameterize.presence || 'project'}-backup.json",
              type: "application/json; charset=utf-8"
  end

  def sprint_seeder
    return unless current_project

    @seeder = QuickSprintSeeder.new(project: current_project).call
  end

  def create_seeded_sprint
    return redirect_to web_sprint_seeder_path, alert: "Select a project first." unless current_project

    result = QuickSprintSeeder.new(project: current_project).create_and_seed!(
      name: params[:name],
      pull_limit: params[:pull_limit],
      actor: current_user
    )
    redirect_to web_sprints_path, notice: "Created #{result[:sprint].name} with #{result[:pulled_count]} seeded issue(s)."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_sprint_seeder_path, alert: e.message
  end

  def momentum
    return unless current_project

    @momentum = ProjectMomentumCalculator.new(project: current_project).call
  end

  def worklog_burn
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    @burn = WorklogBurnAnalyzer.new(project: current_project, days_window: @days).call
  end

  def carryover_risk
    return unless current_project

    @carryover = CarryoverRiskPredictor.new(project: current_project).call
  end

  def label_contrast
    return unless current_project

    @contrast = LabelContrastAuditor.new(project: current_project).call
  end

  def crunch_radar
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    @crunch = CrunchRadarAnalyzer.new(project: current_project, days_ahead: @days).call
  end

  def contributor_matrix
    return unless current_project

    @matrix = ContributorMatrixBuilder.new(project: current_project, team: current_team).call
  end

  def bulk_archive
    return unless current_project

    @stale_days = params[:stale_days].present? ? params[:stale_days].to_i.clamp(7, 365) : 30
    @archiver = BulkIssueArchiver.new(project: current_project, stale_days: @stale_days).call
  end

  def execute_bulk_archive
    return redirect_to web_bulk_archive_path, alert: "Select a project first." unless current_project

    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    return redirect_to web_bulk_archive_path, alert: "Select at least one issue to archive." if issue_ids.empty?

    count = BulkIssueArchiver.new(project: current_project).archive_selected!(issue_ids: issue_ids, actor: current_user)
    redirect_to web_bulk_archive_path, notice: "Archived #{count} issue(s) to Done."
  end

  def webhook_health
    return unless current_project

    @webhooks = WebhookHealthChecker.new(project: current_project).call
  end

  def exec_summary
    return unless current_project

    @summary = ExecutiveSummaryBuilder.new(project: current_project, team: current_team).call
  end

  def download_exec_summary
    return redirect_to web_exec_summary_path, alert: "Select a project first." unless current_project

    pack = ExecutiveSummaryBuilder.new(project: current_project, team: current_team).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-executive-summary.md",
              type: "text/markdown; charset=utf-8"
  end

  def sprint_summary
    return unless current_project

    @summary = SprintGoalSummarizer.new(project: current_project).call
  end

  def quick_clone
    return unless current_project

    @cloner = QuickIssueCloner.new(project: current_project).call
  end

  def duplicate_quick_clone
    return redirect_to web_quick_clone_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    copy = QuickIssueCloner.new(project: current_project).clone!(issue, actor: current_user)
    redirect_to web_quick_clone_path, notice: "Cloned Issue ##{issue.id} into ##{copy.id}."
  end

  def capacity_heatmap
    return unless current_project

    @heatmap = CapacityHeatmapBuilder.new(project: current_project, team: current_team).call
  end

  def filter_audit
    return unless current_project

    @filters = SavedFilterAuditor.new(project: current_project).call
  end

  def access_matrix
    @access = TeamAccessAuditor.new(team: current_team).call
  end

  def aging_buckets
    return unless current_project

    @aging = IssueAgingCalculator.new(project: current_project).call
  end

  def column_bottleneck
    return unless current_project

    @wip = params[:wip].present? ? params[:wip].to_i.clamp(2, 50) : 8
    @bottlenecks = ColumnBottleneckDetector.new(project: current_project, wip_threshold: @wip).call
  end

  def issue_churn
    return unless current_project

    @churn = IssueChurnAnalyzer.new(project: current_project).call
  end

  def mention_tracker
    return unless current_project

    @mentions = MentionTrackerService.new(project: current_project).call
  end

  def scope_stability
    return unless current_project

    @stability = ScopeStabilityScorer.new(project: current_project).call
  end

  def readiness_export
    return unless current_project

    @readiness = ReadinessChecklistExporter.new(project: current_project, team: current_team, user: current_user).call
  end

  def download_readiness_export
    return redirect_to web_readiness_export_path, alert: "Select a project first." unless current_project

    pack = ReadinessChecklistExporter.new(project: current_project, team: current_team, user: current_user).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-readiness-packet.md",
              type: "text/markdown; charset=utf-8"
  end

  def bulk_label
    return unless current_project

    @bulk = BulkLabelAssigner.new(project: current_project).call
  end

  def apply_bulk_label
    return redirect_to web_bulk_label_path, alert: "Select a project first." unless current_project

    label = current_project.labels.find_by(id: params[:label_id])
    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    if label.nil? || issue_ids.empty?
      return redirect_to web_bulk_label_path, alert: "Select a label and at least one issue."
    end

    added = BulkLabelAssigner.new(project: current_project).apply!(issue_ids: issue_ids, label: label, actor: current_user)
    redirect_to web_bulk_label_path, notice: "Applied '#{label.name}' to #{added} issue(s)."
  end

  def spec_clarity
    return unless current_project

    @clarity = SpecClarityAuditor.new(project: current_project).call
  end

  def unassigned_scope
    return unless current_project

    @scope = UnassignedScopeAnalyzer.new(project: current_project).call
  end

  def label_pairs
    return unless current_project

    @pairs = LabelCooccurrenceAnalyzer.new(project: current_project).call
  end

  def flow_alignment
    return unless current_project

    @flow = PriorityFlowChecker.new(project: current_project).call
  end

  def member_activity
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 90) : 30
    @activity = MemberActivityBalancer.new(project: current_project, team: current_team, days_window: @days).call
  end

  def quick_escalate
    return unless current_project

    @escalator = QuickPriorityEscalator.new(project: current_project).call
  end

  def bump_quick_escalate
    return redirect_to web_quick_escalate_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    QuickPriorityEscalator.new(project: current_project).bump_to_high!(issue, actor: current_user)
    redirect_to web_quick_escalate_path, notice: "Bumped Issue ##{issue.id} to high priority."
  end

  def milestone_snapshot
    return unless current_project

    @snapshot = MilestoneSnapshotBuilder.new(project: current_project).call
  end

  def config_health
    return unless current_project

    @config = WorkspaceConfigChecker.new(project: current_project).call
  end

  def velocity_consistency
    return unless current_project

    @consistency = VelocityConsistencyScorer.new(project: current_project).call
  end

  def unlabeled_sweep
    return unless current_project

    @sweeper = UnlabeledIssueSweeper.new(project: current_project).call
  end

  def apply_unlabeled_sweep
    return redirect_to web_unlabeled_sweep_path, alert: "Select a project first." unless current_project

    label = current_project.labels.find_by(id: params[:label_id])
    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    if label.nil? || issue_ids.empty?
      return redirect_to web_unlabeled_sweep_path, alert: "Select a label and at least one issue."
    end

    tagged = UnlabeledIssueSweeper.new(project: current_project).tag_selected!(issue_ids: issue_ids, label: label, actor: current_user)
    redirect_to web_unlabeled_sweep_path, notice: "Tagged #{tagged} unlabeled issue(s) with '#{label.name}'."
  end

  def comment_leaders
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 180) : 30
    @leaders = CommentLeaderboardBuilder.new(project: current_project, days_window: @days).call
  end

  def due_adherence
    return unless current_project

    @adherence = DueDateAdherenceAuditor.new(project: current_project).call
  end

  def prefix_coverage
    return unless current_project

    @prefixes = TemplatePrefixChecker.new(project: current_project).call
  end

  def chain_depth
    return unless current_project

    @chains = BlockerChainDepthCalculator.new(project: current_project).call
  end

  def sprint_control
    return unless current_project

    @board = SprintControlBoard.new(project: current_project).call
  end

  def start_sprint_control
    return redirect_to web_sprint_control_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    sprint.start!
    redirect_to web_sprint_control_path, notice: "Started #{sprint.name}."
  end

  def complete_sprint_control
    return redirect_to web_sprint_control_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.find(params[:id])
    sprint.complete!
    redirect_to web_sprint_control_path, notice: "Completed #{sprint.name}."
  end

  def health_brief
    return unless current_project

    @brief = HealthTrendBriefBuilder.new(project: current_project).call
  end

  def download_health_brief
    return redirect_to web_health_brief_path, alert: "Select a project first." unless current_project

    pack = HealthTrendBriefBuilder.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-health-brief.md",
              type: "text/markdown; charset=utf-8"
  end

  def carryover_trend
    return unless current_project

    @trend = CarryoverTrendCalculator.new(project: current_project).call
  end

  def load_alerts
    return unless current_project

    @alerts = WorkloadAlertScanner.new(project: current_project, team: current_team).call
  end

  def empty_checklists
    return unless current_project

    @empty = EmptyChecklistAuditor.new(project: current_project).call
  end

  def activity_export
    return unless current_project

    @export = ActivityTimelineExporter.new(project: current_project).call
  end

  def download_activity_export
    return redirect_to web_activity_export_path, alert: "Select a project first." unless current_project

    pack = ActivityTimelineExporter.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-activity-timeline.md",
              type: "text/markdown; charset=utf-8"
  end

  def label_heatmap
    return unless current_project

    @heatmap = LabelHeatmapBuilder.new(project: current_project).call
  end

  def sprint_readiness
    return unless current_project

    @readiness = SprintStartReadinessChecker.new(project: current_project).call
  end

  def bulk_due_date
    return unless current_project

    @bulk = BulkDueDateUpdater.new(project: current_project).call
  end

  def apply_bulk_due_date
    return redirect_to web_bulk_due_date_path, alert: "Select a project first." unless current_project

    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    due_date = params[:due_date].present? ? Date.parse(params[:due_date]) : nil
    if issue_ids.empty? || due_date.nil?
      return redirect_to web_bulk_due_date_path, alert: "Select at least one issue and a valid due date."
    end

    count = BulkDueDateUpdater.new(project: current_project).apply!(issue_ids: issue_ids, due_date: due_date, actor: current_user)
    redirect_to web_bulk_due_date_path, notice: "Set due date to #{due_date} on #{count} issue(s)."
  end

  def completion_eta
    return unless current_project

    @eta = ProjectCompletionEtaEstimator.new(project: current_project).call
  end

  def repo_badges
    return unless current_project

    @badges = RepoBadgeAdvisor.new(project: current_project, team: current_team).call
  end

  def moving_avg
    return unless current_project

    @ma = VelocityMovingAverageCalculator.new(project: current_project).call
  end

  def blocker_export
    return unless current_project

    @blockers = BlockerReportExporter.new(project: current_project).call
  end

  def download_blocker_export
    return redirect_to web_blocker_export_path, alert: "Select a project first." unless current_project

    pack = BlockerReportExporter.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-blockers.md",
              type: "text/markdown; charset=utf-8"
  end

  def high_alerts
    return unless current_project

    @alerts = HighPriorityAlertScanner.new(project: current_project).call
  end

  def label_palette
    return unless current_project

    @palette = LabelPaletteOrganizer.new(project: current_project).call
  end

  def word_count_audit
    return unless current_project

    @words = DescriptionWordCountAuditor.new(project: current_project).call
  end

  def fairness_gauge
    return unless current_project

    @gauge = WorkloadFairnessGauge.new(project: current_project, team: current_team).call
  end

  def bulk_downgrade
    return unless current_project

    @downgrader = BulkPriorityDowngrader.new(project: current_project).call
  end

  def apply_bulk_downgrade
    return redirect_to web_bulk_downgrade_path, alert: "Select a project first." unless current_project

    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    return redirect_to web_bulk_downgrade_path, alert: "Select at least one issue." if issue_ids.empty?

    count = BulkPriorityDowngrader.new(project: current_project).downgrade!(issue_ids: issue_ids, actor: current_user)
    redirect_to web_bulk_downgrade_path, notice: "Downgraded #{count} issue(s) to medium priority."
  end

  def burndown_grade
    return unless current_project

    @grader = BurndownHealthGrader.new(project: current_project).call
  end

  def blocker_escalate
    return unless current_project

    @escalator = BlockerAutoEscalator.new(project: current_project).call
  end

  def bump_blocker_escalate
    return redirect_to web_blocker_escalate_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    BlockerAutoEscalator.new(project: current_project).escalate!(issue, actor: current_user)
    redirect_to web_blocker_escalate_path, notice: "Escalated blocker ##{issue.id} to high priority."
  end

  def idle_members
    return unless current_project

    @idle = IdleMemberScanner.new(project: current_project, team: current_team).call
  end

  def label_naming
    return unless current_project

    @naming = LabelNamingChecker.new(project: current_project).call
  end

  def weekday_throughput
    return unless current_project

    @weekday = WeekdayThroughputAnalyzer.new(project: current_project).call
  end

  def subtask_bottlenecks
    return unless current_project

    @bottlenecks = SubtaskBottleneckFinder.new(project: current_project).call
  end

  def sprint_pull
    return unless current_project

    @puller = SprintBacklogPuller.new(project: current_project).call
  end

  def execute_sprint_pull
    return redirect_to web_sprint_pull_path, alert: "Select a project first." unless current_project

    sprint = current_project.sprints.where(status: "active").order(created_at: :desc).first
    issue_ids = Array(params[:issue_ids]).map(&:to_i).reject(&:zero?)
    if sprint.nil? || issue_ids.empty?
      return redirect_to web_sprint_pull_path, alert: "Ensure an active sprint exists and select at least one issue."
    end

    count = SprintBacklogPuller.new(project: current_project).pull!(issue_ids: issue_ids, sprint: sprint, actor: current_user)
    redirect_to web_sprint_pull_path, notice: "Pulled #{count} issue(s) into #{sprint.name}."
  end

  def governance_export
    return unless current_project

    @export = GovernanceSummaryExporter.new(project: current_project).call
  end

  def download_governance_export
    return redirect_to web_governance_export_path, alert: "Select a project first." unless current_project

    pack = GovernanceSummaryExporter.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-governance-summary.md",
              type: "text/markdown; charset=utf-8"
  end

  def stale_sprints
    return unless current_project

    @stale_sprints = StaleSprintDetector.new(project: current_project).call
  end

  def orphan_subtasks
    return unless current_project

    @orphan_subtasks = OrphanedSubtaskScanner.new(project: current_project).call
  end

  def resolve_orphan_subtasks
    return redirect_to web_orphan_subtasks_path, alert: "Select a project first." unless current_project

    count = OrphanedSubtaskScanner.new(project: current_project).resolve_all!(actor: current_user)
    redirect_to web_orphan_subtasks_path, notice: "Marked #{count} orphaned subtask(s) as completed."
  end

  def priority_drift
    return unless current_project

    @drift = PriorityDriftMonitor.new(project: current_project).call
  end

  def comment_ratio
    return unless current_project

    @density = CommentDensityAnalyzer.new(project: current_project).call
  end

  def velocity_forecast
    return unless current_project

    @forecast = SprintVelocityForecaster.new(project: current_project).call
  end

  def auto_assign_unassigned
    return unless current_project

    @balanced = UnassignedBalancedAssigner.new(project: current_project, team: current_team).call
  end

  def run_auto_assign_unassigned
    return redirect_to web_auto_assign_unassigned_path, alert: "Select a project first." unless current_project

    count = UnassignedBalancedAssigner.new(project: current_project, team: current_team).auto_assign!(limit: 5, actor: current_user)
    redirect_to web_auto_assign_unassigned_path, notice: "Assigned #{count} unassigned issue(s) across the team."
  end

  def due_clusters
    return unless current_project

    @clusters = DueDateClusterMapper.new(project: current_project).call
  end

  def quick_digest
    return unless current_project

    @digest = ProjectQuickDigestExporter.new(project: current_project).call
  end

  def download_quick_digest
    return redirect_to web_quick_digest_path, alert: "Select a project first." unless current_project

    pack = ProjectQuickDigestExporter.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-quick-digest.md",
              type: "text/markdown; charset=utf-8"
  end

  def backlog_age
    return unless current_project

    @backlog_age = BacklogAgeAnalyzer.new(project: current_project).call
  end

  def sprint_churn
    return unless current_project

    @churn = SprintScopeChurnTracker.new(project: current_project).call
  end

  def checklist_completion
    return unless current_project

    @checklist = ChecklistCompletionAuditor.new(project: current_project).call
  end

  def top_commenters
    return unless current_project

    @commenters = TopCommentersAnalyzer.new(project: current_project).call
  end

  def unlinked_blockers
    return unless current_project

    @unlinked = UnlinkedBlockerDetector.new(project: current_project).call
  end

  def zero_worklog
    return unless current_project

    @zero_worklog = ZeroWorklogScanner.new(project: current_project).call
  end

  def critical_escalation
    return unless current_project

    @escalation = CriticalEscalationQueue.new(project: current_project).call
  end

  def promote_critical_escalation
    return redirect_to web_critical_escalation_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    CriticalEscalationQueue.new(project: current_project).promote!(issue, actor: current_user)
    redirect_to web_critical_escalation_path, notice: "Promoted ##{issue.id} to critical priority."
  end

  def retro_export
    return unless current_project

    @retro = SprintRetroExporter.new(project: current_project).call
  end

  def download_retro_export
    return redirect_to web_retro_export_path, alert: "Select a project first." unless current_project

    pack = SprintRetroExporter.new(project: current_project).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-sprint-retro.md",
              type: "text/markdown; charset=utf-8"
  end

  def schema_inspector
    @schema = SchemaHealthInspector.new.call
  end

  def security_audit
    @audit = SecurityPostureAuditor.new(project: current_project).call
  end

  def queue_inspector
    @queue = JobQueueInspector.new.call
  end

  def routes_explorer
    @routes_data = RouteCatalogExplorer.new(query: params[:q], verb: params[:verb]).call
  end

  def runtime_info
    @runtime = RuntimeDiagnosticsInspector.new.call
  end

  def integrity_check
    @integrity = DataIntegrityChecker.new.call
  end

  def headers_inspector
    @headers = ResponseHeadersInspector.new.call
  end

  def cache_inspector
    @cache = CacheHealthInspector.new.call
  end

  def storage_inspector
    @storage = StorageUsageAnalyzer.new.call
  end

  def jwt_inspector
    @jwt = params[:token].present? ? JwtTokenInspector.new(token: params[:token]).call : nil
  end

  def tech_dossier
    @dossier = TechDossierExporter.new(project: current_project).call
  end

  def download_tech_dossier
    pack = TechDossierExporter.new(project: current_project).call
    send_data pack[:markdown], filename: "bugtrackr-tech-dossier.md", type: "text/markdown; charset=utf-8"
  end

  def db_benchmark
    @bench = DbBenchmarkRunner.new.call
  end

  def crypto_check
    @crypto = CryptoDiagnosticsTool.new.call
  end

  def env_checklist
    @env_check = EnvChecklistAuditor.new.call
  end

  def openapi_summary
    @spec_summary = OpenapiSpecSummarizer.new.call
  end

  def webhook_playground
    @webhook_secret = params[:secret].presence || "whsec_demo_secret"
    @webhook_payload = params[:payload].presence || '{"event":"issue.updated","issue_id":1}'
    @sig_result = WebhookSignatureBuilder.new(payload: @webhook_payload, secret: @webhook_secret).call
  end

  def sla_breach_scan
    days = params[:days].presence || 7
    @sla = SlaBreachScanner.new(project: current_project, threshold_days: days).call
  end

  def db_table_stats
    @db_stats = DbTableStatsInspector.new.call
  end

  def json_validator
    @raw_json = params[:raw_json].presence || '{"status":"ok","items":[1,2,3]}'
    @json_result = JsonPayloadValidator.new(raw_json: @raw_json).call
  end

  def password_audit
    @candidate = params[:candidate].presence || "BugTrackr!2026"
    @entropy = PasswordEntropyEstimator.new(candidate: @candidate).call
  end

  def regex_tester
    @pattern = params[:pattern].presence || "BUG-\\d+"
    @sample_text = params[:text].presence || "Fixed BUG-104 and BUG-209"
    @regex_result = RegexPatternTester.new(pattern: @pattern, text: @sample_text).call
  end

  def encoding_tool
    @enc_input = params[:input].presence || "BugTrackr API v1"
    @enc_result = EncodingTransformTool.new(input: @enc_input).call
  end

  def id_generator
    @ids = IdentifierGeneratorTool.new(count: 5).call
  end

  def db_index_audit
    @index_audit = DbIndexAuditor.new.call
  end

  def cron_helper
    @cron_expr = params[:expression].presence || "*/15 * * * *"
    @cron_result = CronScheduleExplainer.new(expression: @cron_expr).call
  end

  def hash_tool
    @hash_input = params[:input].presence || "BugTrackr"
    @hashes = HashDigestTool.new(input: @hash_input).call
  end

  def http_codes
    @http_ref = HttpStatusReference.new(query: params[:q]).call
  end

  def epoch_tool
    @epoch_input = params[:input].presence || Time.current.to_i.to_s
    @epoch = EpochConverterTool.new(input: @epoch_input).call
  end

  def url_inspector
    @url_input = params[:url].presence || "#{request.base_url}/api/v1/metrics?format=prometheus"
    @url_info = UrlQueryInspector.new(url: @url_input).call
  end

  def contrast_check
    @fg_hex = params[:fg].presence || "#ffffff"
    @bg_hex = params[:bg].presence || "#0f172a"
    @contrast = ColorContrastChecker.new(fg: @fg_hex, bg: @bg_hex).call
  end

  def subnet_calc
    @cidr_input = params[:cidr].presence || "10.0.0.0/24"
    @subnet = SubnetCalculatorTool.new(cidr: @cidr_input).call
  end

  def csv_json_tool
    @csv_input = params[:csv].presence || "id,title,priority\n1,Login Timeout,high\n2,UI Alignment,low"
    @csv_result = CsvJsonConverter.new(csv_text: @csv_input).call
  end

  def diff_tool
    @left_text = params[:left].presence || "status=todo\npriority=medium"
    @right_text = params[:right].presence || "status=in_progress\npriority=medium"
    @diff_result = TextDiffInspector.new(left: @left_text, right: @right_text).call
  end

  def mime_lookup
    @mime_ref = MimeTypeReference.new(query: params[:q]).call
  end

  def slug_tool
    @slug_input = params[:text].presence || "Fix OAuth Token Refresh"
    @slug_out = SlugGeneratorTool.new(text: @slug_input).call
  end

  def query_explain
    @explain = QueryExplainInspector.new(preset: params[:preset]).call
  end

  def markdown_preview
    @md_input = params[:md].presence || "# Release Notes\n- Fixed **auth** token `refresh`"
    @md_result = MarkdownPreviewRenderer.new(markdown: @md_input).call
  end

  def yaml_json_tool
    @yaml_input = params[:yaml].presence || "app: BugTrackr\nversion: 1\nfeatures:\n  - kanban\n  - api"
    @yaml_result = YamlJsonConverter.new(yaml_text: @yaml_input).call
  end

  def email_lint
    @email_input = params[:email].presence || "engineer@bugtrackr.local"
    @email_result = EmailAddressLinter.new(email: @email_input).call
  end

  def semver_tool
    @semver_input = params[:version].presence || "1.4.2"
    @semver = SemverCalculatorTool.new(version: @semver_input).call
  end

  def cors_headers
    @cors_headers = SecurityHeaderPresetBuilder.new(origin: params[:origin]).call
  end

  def jwt_builder
    @jwt_ttl = (params[:ttl].presence || 60).to_i
    @jwt_sample = JwtSampleBuilder.new(user_id: current_user.id, ttl_minutes: @jwt_ttl).call
  end

  def json_yaml_tool
    @json_input = params[:json].presence || '{"app":"BugTrackr","api":"v1"}'
    @json_yaml = JsonYamlConverter.new(json_text: @json_input).call
  end

  def char_inspector
    @char_input = params[:text].presence || "BugTrackr!"
    @char_info = CharCodepointInspector.new(text: @char_input).call
  end

  def schema_ddl
    @ddl_out = SchemaDdlExporter.new.call
  end

  def rate_calc
    @rate = RateLimitCalculator.new(
      requests: params[:requests].presence || 120,
      window_seconds: params[:window].presence || 60
    ).call
  end

  def migrations_view
    @migrations = MigrationHistoryInspector.new.call
  end

  def json_flatten
    @flat_input = params[:raw_json].presence || '{"issue":{"id":1,"priority":"high"},"tags":["api","v1"]}'
    @flat = JsonKeyFlattener.new(raw_json: @flat_input).call
  end

  def key_fingerprint
    @fp_input = params[:material].presence || "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBugTrackr"
    @fp = KeyFingerprintFormatter.new(material: @fp_input).call
  end

  def xml_validator
    @xml_input = params[:xml].presence || "<bugtrackr><issue id=\"1\" priority=\"high\"/></bugtrackr>"
    @xml_out = XmlPayloadValidator.new(xml_text: @xml_input).call
  end

  def basic_auth_tool
    @auth_user = params[:username].presence || "api_client"
    @auth_pass = params[:password].presence || "demo_token"
    @basic_auth = BasicAuthHeaderBuilder.new(username: @auth_user, password: @auth_pass).call
  end

  def pool_inspector
    @pool = DbPoolInspector.new.call
  end

  def md_table_tool
    @md_csv = params[:csv].presence || "Endpoint,Method,Auth\n/api/v1/issues,GET,JWT\n/api/v1/health,GET,Public"
    @md_table = MarkdownTableBuilder.new(csv_text: @md_csv).call
  end

  def color_converter
    @hex_in = params[:hex].presence || "#ef4444"
    @color = ColorFormatConverter.new(hex: @hex_in).call
  end

  def jwt_claims
    @claims = JwtClaimsInspector.new(
      subject: params[:sub],
      ttl_minutes: params[:ttl].presence || 60
    ).call
  end

  def query_builder
    @qs_base = params[:base_url].presence || "#{request.base_url}/api/v1/issues"
    @qs_pairs = params[:pairs].presence || "priority=high\nlimit=25"
    @qs = QueryStringBuilder.new(base_url: @qs_base, pairs_text: @qs_pairs).call
  end

  def env_redactor
    @env_raw = params[:env_text].presence || "APP_ENV=production\nJWT_SECRET=demo_secret\nPORT=3000"
    @redacted = EnvSecretRedactor.new(env_text: @env_raw).call
  end

  def json_dedupe
    @dedupe_in = params[:raw_json].presence || '["bug","api","bug","urgent"]'
    @dedupe = JsonArrayDeduplicator.new(raw_json: @dedupe_in).call
  end

  def ip_classifier
    @ip_in = params[:ip].presence || "10.0.0.1"
    @ip_info = IpAddressClassifier.new(ip: @ip_in).call
  end

  def log_analyzer
    @log_in = params[:logs].presence || "INFO Server started\nWARN Slow query\nERROR Timeout"
    @log_stats = LogSeverityAnalyzer.new(logs: @log_in).call
  end

  def curl_builder
    @curl_url = params[:url].presence || "#{request.base_url}/api/v1/health"
    @curl_token = params[:token].to_s
    @curl_body = params[:body].to_s
    @curl_out = CurlCommandBuilder.new(
      method: params[:http_method],
      url: @curl_url,
      token: @curl_token,
      body: @curl_body
    ).call
  end

  def column_defaults
    @col_info = ColumnDefaultsInspector.new(table: params[:table]).call
  end

  def json_canonical
    @canon_in = params[:raw_json].presence || '{"z":1,"a":{"d":4,"b":2}}'
    @canon = JsonCanonicalizer.new(raw_json: @canon_in).call
  end

  def text_metrics
    @text_in = params[:text].presence || "BugTrackr release notes and issue specification summary."
    @metrics = TextMetricsAnalyzer.new(text: @text_in).call
  end

  def dsn_parser
    @dsn_in = params[:dsn].presence || "postgres://bugtrackr:demo_pass@localhost:5432/bugtrackr_dev"
    @dsn_out = DsnUrlInspector.new(dsn: @dsn_in).call
  end

  def ua_inspector
    @ua_in = params[:ua].presence || request.user_agent.to_s
    @ua_out = UserAgentParserTool.new(user_agent: @ua_in).call
  end

  def index_list
    @idx_list = DbIndexListInspector.new.call
  end

  def json_csv_tool
    @json_csv_in = params[:raw_json].presence || '[{"id":1,"title":"Auth Bug"},{"id":2,"title":"API Docs"}]'
    @json_csv = JsonCsvConverter.new(raw_json: @json_csv_in).call
  end

  def uuid_inspector
    @uuid_in = params[:uuid].presence || "550e8400-e29b-41d4-a716-446655440000"
    @uuid_out = UuidVersionInspector.new(uuid: @uuid_in).call
  end

  def md_outline
    @md_outline_in = params[:md].presence || "# Overview\nSee [API Docs](/docs)\n## Endpoints"
    @outline = MarkdownOutlineExtractor.new(markdown: @md_outline_in).call
  end

  def cache_header_tool
    @cc = CacheControlBuilder.new(
      visibility: params[:visibility].presence || "public",
      max_age: params[:max_age].presence || 300,
      swr: params[:swr].presence || 60
    ).call
  end

  def fk_map
    @fk_map = ForeignKeyMapInspector.new.call
  end

  def json_schema_infer
    @schema_in = params[:raw_json].presence || '{"id":1,"title":"Bug","priority":"high","active":true}'
    @schema_out = JsonSchemaInferrer.new(raw_json: @schema_in).call
  end

  def bitwise_tool
    @bit_in = params[:input].presence || "0xFF"
    @bit_out = BitwiseNumberInspector.new(input: @bit_in).call
  end

  def sla_hours_tool
    @sla_est = BusinessHoursEstimator.new(sla_hours: params[:hours].presence || 16).call
  end

  def endpoint_bench
    @bench_out = LocalHealthBenchmarker.new.call
  end

  def csv_profiler
    @csv_prof_in = params[:csv].presence || "priority,owner\nhigh,Ada\nhigh,Linus\nlow,"
    @csv_prof = CsvColumnProfiler.new(csv_text: @csv_prof_in).call
  end

  def json_diff_tool
    @jdiff_left = params[:left].presence || '{"status":"todo","priority":"medium"}'
    @jdiff_right = params[:right].presence || '{"status":"done","priority":"high","owner":"Ada"}'
    @jdiff = JsonDiffCalculator.new(left_json: @jdiff_left, right_json: @jdiff_right).call
  end

  def token_policy_gen
    @ptok = PolicyTokenGenerator.new(
      length: params[:length].presence || 24,
      mode: params[:mode].presence || "alnum"
    ).call
  end

  def duration_calc
    @dur_start = params[:start_at].presence || 2.hours.ago.utc.iso8601
    @dur_end = params[:end_at].presence || Time.current.utc.iso8601
    @dur = DurationIntervalCalculator.new(start_at: @dur_start, end_at: @dur_end).call
  end

  def backoff_sim
    @backoff = RetryBackoffSimulator.new(
      base_seconds: params[:base].presence || 5,
      attempts: params[:attempts].presence || 5,
      max_seconds: params[:max].presence || 300
    ).call
  end

  def table_snapshot
    @snap = TableSnapshotCollector.new.call
  end

  def json_pluck
    @pluck_key = params[:key].presence || "title"
    @pluck_in = params[:raw_json].presence || '[{"id":1,"title":"Auth Bug"},{"id":2,"title":"API Docs"}]'
    @pluck = JsonArrayPlucker.new(raw_json: @pluck_in, key: @pluck_key).call
  end

  def data_uri_tool
    @duri_content = params[:content].presence || '{"status":"ok"}'
    @duri = DataUriEncoder.new(mime: params[:mime], content: @duri_content).call
  end

  def sql_in_tool
    @sql_items = params[:items].presence || "101, 102, 103"
    @sql_quote = params[:quote] == "1"
    @sql_in = SqlInListFormatter.new(raw_items: @sql_items, quote_strings: @sql_quote).call
  end

  def hmac_tool
    @hmac_secret = params[:secret].presence || "demo_secret"
    @hmac_msg = params[:message].presence || "issue.updated:1"
    @hmac = HmacMultiSigner.new(secret: @hmac_secret, message: @hmac_msg).call
  end

  def pk_inspector
    @pk = PrimaryKeyInspector.new.call
  end

  def json_null_audit
    @null_in = params[:raw_json].presence || '{"id":1,"assignee":null,"notes":""}'
    @null_audit = JsonNullAuditor.new(raw_json: @null_in).call
  end

  def regex_escape
    @re_out = RegexEscapeTool.new(input: params[:input].presence || "v1.2+hotfix?").call
  end

  def calendar_calc
    @cal_in = params[:date].presence || Date.current.iso8601
    @cal = CalendarQuarterCalculator.new(date_str: @cal_in).call
  end

  def link_header_tool
    @link_base = params[:base_url].presence || "#{request.base_url}/api/v1/issues"
    @link_hdr = PaginationLinkHeaderBuilder.new(
      base_url: @link_base,
      page: params[:page].presence || 2,
      total_pages: params[:total].presence || 5
    ).call
  end

  def type_dist
    @type_dist = ColumnTypeDistribution.new.call
  end

  def json_groupby
    @jgroup_key = params[:key].presence || "priority"
    @jgroup_in = params[:raw_json].presence || '[{"priority":"high"},{"priority":"low"},{"priority":"high"}]'
    @jgroup = JsonGroupByCounter.new(raw_json: @jgroup_in, key: @jgroup_key).call
  end

  def slug_batch_tool
    @slug_lines = params[:lines].presence || "Fix Login\nFix Login\nAdd API Docs"
    @slug_batch = SlugBatchGenerator.new(lines_text: @slug_lines).call
  end

  def color_shades
    @shades_in = params[:hex].presence || "#ef4444"
    @shades = ColorShadeGenerator.new(hex: @shades_in).call
  end

  def csp_builder
    @csp_def = params[:default_src].presence || "'self'"
    @csp_scr = params[:script_src].presence || "'self'"
    @csp_img = params[:img_src].presence || "'self' data:"
    @csp_conn = params[:connect_src].presence || "'self'"
    @csp = CspPolicyBuilder.new(
      default_src: @csp_def,
      script_src: @csp_scr,
      img_src: @csp_img,
      connect_src: @csp_conn
    ).call
  end

  def nullable_audit
    @nullable = NullableColumnsAuditor.new.call
  end

  def json_minify
    @min_in = params[:raw_json].presence || "{\n  \"status\": \"ok\",\n  \"items\": [1, 2]\n}"
    @min = JsonMinifierTool.new(raw_json: @min_in).call
  end

  def path_splitter
    @path_in = params[:path].presence || "/api/v1/teams/1/projects/2/issues/3"
    @path_out = UrlPathSplitter.new(path: @path_in).call
  end

  def ms_diff_tool
    now_ms = (Time.current.to_f * 1000).round
    @ms_diff = MillisecondDiffCalculator.new(
      start_ms: params[:start_ms].presence || (now_ms - 15_500),
      end_ms: params[:end_ms].presence || now_ms
    ).call
  end

  def hsts_builder
    @hsts = HstsHeaderBuilder.new(
      max_age: params[:max_age].presence || 31_536_000,
      include_subdomains: params[:subdomains].nil? ? true : params[:subdomains] == "1",
      preload: params[:preload] == "1"
    ).call
  end

  def timestamp_audit
    @ts_audit = TimestampColumnsAuditor.new.call
  end

  def json_sort_tool
    @jsort_in = params[:raw_json].presence || '["zebra","alpha","middle"]'
    @jsort_desc = params[:desc] == "1"
    @jsort = JsonArraySorter.new(raw_json: @jsort_in, descending: @jsort_desc).call
  end

  def domain_parser
    @dom_in = params[:url].presence || "#{request.base_url}/api/v1/health"
    @dom = UrlDomainExtractor.new(url: @dom_in).call
  end

  def uuid_batch_tool
    @pid = PrefixedIdBatchGenerator.new(
      prefix: params[:prefix].presence || "iss",
      count: params[:count].presence || 5
    ).call
  end

  def referrer_policy_tool
    @referrer_policy = ReferrerPolicyBuilder.new(
      policy: params[:policy].presence || "strict-origin-when-cross-origin",
      camera: params[:camera] == "1",
      microphone: params[:microphone] == "1"
    ).call
  end

  def table_naming_audit
    @table_audit = TableNamingAuditor.new.call
  end

  def json_remap
    @raw_json = params[:raw_json].presence || '{"old_key": 1, "status": "open"}'
    @from_key = params[:from_key].presence || "old_key"
    @to_key = params[:to_key].presence || "new_key"
    @json_remap = JsonKeyRemapper.new(raw_json: @raw_json, from_key: @from_key, to_key: @to_key).call
  end

  def md_stats
    @markdown_input = params[:markdown].presence || "# Release Notes\n- Fixed login\n[Changelog](https://example.com)"
    @md_stats = MarkdownStatsAnalyzer.new(markdown: @markdown_input).call
  end

  def month_bounds
    @month_bounds = MonthBoundsCalculator.new(month_str: params[:month]).call
  end

  def csp_header_tool
    @csp = CspHeaderBuilder.new(
      default_src: params[:default_src].presence || "'self'",
      script_src: params[:script_src].presence || "'self'",
      img_src: params[:img_src].presence || "'self'",
      frame_ancestors: params[:frame_ancestors].presence || "'none'"
    ).call
  end

  def foreign_key_audit
    @fk_audit = ForeignKeyAuditor.new.call
  end

  def json_depth_tool
    @raw_json = params[:raw_json].presence || '{"issue": {"labels": ["bug", "urgent"]}}'
    @json_depth = JsonDepthAnalyzer.new(raw_json: @raw_json).call
  end

  def slugify_batch
    @lines_text = params[:lines_text].presence || "Fix Login Bug\nAdd Webhook Retry"
    @slug_batch = SlugifyBatchTool.new(lines_text: @lines_text).call
  end

  def quarter_bounds
    @quarter_bounds = QuarterBoundsCalculator.new(quarter_str: params[:quarter]).call
  end

  def cors_header_tool
    @cors = CorsHeaderBuilder.new(
      origin: params[:origin].presence || "https://app.bugtrackr.dev",
      methods: params[:methods],
      credentials: params[:credentials] == "1"
    ).call
  end

  def primary_key_audit
    @pk_audit = PrimaryKeyAuditor.new.call
  end

  def yaml_validator
    @raw_yaml = params[:raw_yaml].presence || "service: bugtrackr\nversion: 1\n"
    @yaml_val = YamlSyntaxValidator.new(raw_yaml: @raw_yaml).call
  end

  def base64_tool
    @b64_input = params[:text].presence || "bugtrackr"
    @b64 = Base64CodecTool.new(text: @b64_input, mode: params[:mode].presence || "encode").call
  end

  def week_number_tool
    @week_calc = WeekNumberCalculator.new(date_str: params[:date]).call
  end

  def cache_control_tool
    @cache_ctrl = HttpCacheDirectiveBuilder.new(
      mode: params[:mode].presence || "public",
      max_age: params[:max_age].presence || 300,
      swr: params[:swr].presence || 60
    ).call
  end

  def nullability_audit
    @null_audit = NullabilityAuditor.new.call
  end

  def hex_color_tool
    @hex_input = params[:hex].presence || "#3b82f6"
    @hex_color = HexColorConverter.new(hex: @hex_input).call
  end

  def word_frequency_tool
    @freq_text = params[:text].presence || "bug fix sprint release bug triage fix"
    @word_freq = WordFrequencyAnalyzer.new(text: @freq_text).call
  end

  def leap_year_tool
    @leap_check = LeapYearChecker.new(year: params[:year]).call
  end

  def nosniff_header_tool
    @nosniff = XContentTypeHeaderTool.new(
      frame_option: params[:frame_option].presence || "DENY",
      coop: params[:coop].presence || "same-origin"
    ).call
  end

  def index_coverage_audit
    @index_audit = IndexCoverageAuditor.new.call
  end

  def query_string_tool
    @raw_query = params[:raw_query].presence || "?status=open&priority=high"
    @qs = UrlQueryStringParser.new(raw_query: @raw_query).call
  end

  def line_ending_tool
    @eol_input = params[:text].presence || "line1\r\nline2\n"
    @eol = LineEndingNormalizer.new(text: @eol_input, target: params[:target].presence || "lf").call
  end

  def epoch_duration_tool
    @seconds_input = params[:seconds].presence || "3661"
    @duration = EpochDurationFormatter.new(seconds: @seconds_input).call
  end

  def robots_txt_tool
    @disallow_paths = params[:disallow_paths].presence || "/admin\n/api/"
    @sitemap_url = params[:sitemap_url].presence || "https://bugtrackr.dev/sitemap.xml"
    @robots = RobotsTxtGenerator.new(
      user_agent: params[:user_agent].presence || "*",
      disallow_paths: @disallow_paths,
      sitemap_url: @sitemap_url
    ).call
  end

  def schema_version_audit
    @schema_ver = SchemaVersionChecker.new.call
  end

  def csv_header_tool
    @csv_input = params[:csv_text].presence || "id,title,priority\n1,Login Bug,high"
    @csv_inspect = CsvHeaderInspector.new(csv_text: @csv_input).call
  end

  def text_case_tool
    @case_result = TextCaseConverter.new(text: params[:text].presence || "BugTrackr Issue Sync").call
  end

  def timezone_offset_tool
    @zone_input = params[:zone].presence || "UTC"
    @tz_check = TimezoneOffsetChecker.new(zone_name: @zone_input).call
  end

  def sitemap_xml_tool
    @urls_input = params[:urls_text].presence || "https://bugtrackr.dev/\nhttps://bugtrackr.dev/commands"
    @priority_input = params[:priority].presence || "0.8"
    @sitemap = SitemapXmlGenerator.new(urls_text: @urls_input, priority: @priority_input).call
  end

  def table_row_audit
    @row_est = TableRowEstimator.new.call
  end

  def regex_tester_tool
    @regex_pattern = params[:pattern].presence || 'issue-(\d+)'
    @regex_text = params[:text].presence || "fix/issue-42"
    @regex_res = RegexTesterTool.new(pattern: @regex_pattern, text: @regex_text).call
  end

  def hash_digest_tool
    @digest_input = params[:text].presence || "bugtrackr"
    @digest = HashDigestGenerator.new(text: @digest_input).call
  end

  def cidr_range_tool
    @cidr_input = params[:cidr].presence || "10.0.0.0/24"
    @cidr_res = CidrRangeCalculator.new(cidr: @cidr_input).call
  end

  def tls_header_tool
    @tls = StrictTransportInspector.new(
      max_age: params[:max_age].presence || 31_536_000,
      include_subdomains: params[:include_subdomains] != "0",
      cross_domain: params[:cross_domain].presence || "none"
    ).call
  end

  def column_type_audit
    @col_types = ColumnTypeAuditor.new.call
  end

  def uuid_v4_tool
    @uuid_res = UuidV4GeneratorTool.new(
      count: params[:count].presence || 5,
      uppercase: params[:uppercase] == "1"
    ).call
  end

  def json_pretty_tool
    @raw_json = params[:raw_json].presence || '{"service":"bugtrackr","status":"ok"}'
    @json_pretty = JsonPrettyFormatter.new(raw_json: @raw_json, indent: params[:indent].presence || 2).call
  end

  def semver_compare_tool
    @version_a = params[:version_a].presence || "2.1.0"
    @version_b = params[:version_b].presence || "2.0.0"
    @semver_cmp = SemverComparatorTool.new(version_a: @version_a, version_b: @version_b).call
  end
end
