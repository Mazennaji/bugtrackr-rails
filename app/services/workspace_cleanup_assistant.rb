class WorkspaceCleanupAssistant
  def initialize(project:, team:, user:)
    @project = project
    @team = team
    @user = user
  end

  def call
    unused_labels = find_unused_labels
    empty_sprints = find_empty_completed_sprints
    stale_deps = find_resolved_dependencies
    expired_invites = find_expired_invitations
    read_notifs_count = @user.notifications.where.not(read_at: nil).count

    categories = [
      {
        key: "unused_labels",
        title: "Unused Color Labels",
        description: "Project labels currently attached to zero issues.",
        count: unused_labels.size,
        preview: unused_labels.map(&:name).first(8)
      },
      {
        key: "empty_completed_sprints",
        title: "Empty Completed Sprints",
        description: "Closed sprints containing zero linked issues.",
        count: empty_sprints.size,
        preview: empty_sprints.map(&:name).first(8)
      },
      {
        key: "resolved_dependencies",
        title: "Fully Shipped Dependency Links",
        description: "Blocker links where both upstream and downstream issues are already in Done.",
        count: stale_deps.size,
        preview: stale_deps.first(6).map { |d| "##{d.blocker_id} -> ##{d.issue_id}" }
      },
      {
        key: "expired_invitations",
        title: "Expired Team Invitations",
        description: "Unaccepted invitation tokens past their expiration date.",
        count: expired_invites.size,
        preview: expired_invites.map(&:email).first(6)
      },
      {
        key: "read_notifications",
        title: "Archived Read Notifications",
        description: "Already-read personal notification entries.",
        count: read_notifs_count,
        preview: read_notifs_count.positive? ? [ "#{read_notifs_count} read alerts" ] : []
      }
    ]

    {
      total_reclaimable: categories.sum { |c| c[:count] },
      categories: categories
    }
  end

  def execute!(category_key)
    case category_key.to_s
    when "unused_labels"
      records = find_unused_labels
      count = records.size
      records.each(&:destroy)
      count
    when "empty_completed_sprints"
      records = find_empty_completed_sprints
      count = records.size
      records.each(&:destroy)
      count
    when "resolved_dependencies"
      records = find_resolved_dependencies
      count = records.size
      records.each(&:destroy)
      count
    when "expired_invitations"
      records = find_expired_invitations
      count = records.size
      records.each(&:destroy)
      count
    when "read_notifications"
      @user.notifications.where.not(read_at: nil).delete_all
    else
      0
    end
  end

  private

  def find_unused_labels
    return [] unless @project

    used_ids = IssueLabel.joins(:label).where(labels: { project_id: @project.id }).distinct.pluck(:label_id)
    scope = @project.labels.order(:name)
    used_ids.any? ? scope.where.not(id: used_ids).to_a : scope.to_a
  end

  def find_empty_completed_sprints
    return [] unless @project

    @project.sprints.where(status: "completed").includes(:issues).select { |sp| sp.issues.empty? }
  end

  def find_resolved_dependencies
    return [] unless @project

    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    return [] unless done_col_id

    IssueDependency.joins(issue: :column)
                   .where(columns: { project_id: @project.id })
                   .includes(:issue, :blocker)
                   .select { |d| d.issue.column_id == done_col_id && d.blocker.column_id == done_col_id }
  end

  def find_expired_invitations
    return [] unless @team

    @team.team_invitations.where(accepted_at: nil).where("expires_at <= ?", Time.current).to_a
  end
end
