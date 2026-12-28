class Web::WorkspaceController < Web::BaseController
  skip_before_action :require_login!, :load_sidebar_context, only: [ :toggle_theme ]

  def search
    @query = params[:q].to_s.strip
    @priority_filter = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : ""
    if @query.present? || @priority_filter.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      team_ids = current_user.team_members.select(:team_id)

      @found_projects = if @query.present?
        Project.where(team_id: team_ids).where("name ILIKE :q OR description ILIKE :q", q: pattern).limit(10)
      else
        []
      end

      issues_scope = Issue.joins(column: :project).includes(:assignee, :labels, column: :project)
                          .where(projects: { team_id: team_ids })
      issues_scope = issues_scope.where("issues.title ILIKE :q OR issues.description ILIKE :q", q: pattern) if @query.present?
      issues_scope = issues_scope.where(priority: @priority_filter) if @priority_filter.present?
      @found_issues = issues_scope.by_severity.limit(30)

      @found_comments = if @query.present?
        Comment.joins(issue: { column: :project }).includes(:user, issue: { column: :project })
               .where(projects: { team_id: team_ids })
               .where("comments.body ILIKE :q", q: pattern)
               .order(created_at: :desc).limit(15)
      else
        []
      end

      @found_sprints = if @query.present?
        Sprint.joins(:project).includes(:project)
              .where(projects: { team_id: team_ids })
              .where("sprints.name ILIKE :q OR sprints.goal ILIKE :q", q: pattern)
              .order(created_at: :desc).limit(10)
      else
        []
      end
    else
      @found_projects = []
      @found_issues = []
      @found_comments = []
      @found_sprints = []
    end
  end

  def export_search_csv
    @query = params[:q].to_s.strip
    @priority_filter = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : ""
    team_ids = current_user.team_members.select(:team_id)
    issues_scope = Issue.joins(column: :project).includes(:assignee, column: :project).where(projects: { team_id: team_ids })
    if @query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      issues_scope = issues_scope.where("issues.title ILIKE :q OR issues.description ILIKE :q", q: pattern)
    end
    issues_scope = issues_scope.where(priority: @priority_filter) if @priority_filter.present?

    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "ID", "Title", "Priority", "Project", "Stage", "Assignee", "Due Date" ].map(&escape).join(",") ]
    issues_scope.by_severity.limit(100).each do |i|
      rows << [ i.id, i.title, i.priority, i.column.project.name, i.column.name, i.assignee&.name || "Unassigned", i.due_date&.to_date ].map(&escape).join(",")
    end

    send_data "#{rows.join("\n")}\n", filename: "bugtrackr-search-results.csv", type: "text/csv; charset=utf-8"
  end

  def bookmarks
    @query = params[:q].to_s.strip
    @priority_filter = Issue::PRIORITIES.include?(params[:priority]) ? params[:priority] : ""
    scope = current_user.bookmarks.includes(issue: { column: :project }).order(created_at: :desc)
    @bookmarks = scope.select do |b|
      matches_q = @query.blank? || b.issue.title.downcase.include?(@query.downcase)
      matches_p = @priority_filter.blank? || b.issue.priority == @priority_filter
      matches_q && matches_p
    end
  end

  def destroy_bookmark
    current_user.bookmarks.find(params[:id]).destroy
    redirect_to web_bookmarks_path, notice: "Bookmark removed."
  end

  def export_bookmarks_md
    bookmarks = current_user.bookmarks.includes(issue: { column: :project }).order(created_at: :desc)
    lines = [ "# Bookmarked Issues (#{bookmarks.size})", "" ]
    bookmarks.each do |b|
      i = b.issue
      lines << "- **##{i.id} #{i.title}** [#{i.priority}] (#{i.column.project.name} / #{i.column.name})"
    end
    send_data lines.join("\n"), filename: "bookmarked-issues.md", type: "text/markdown; charset=utf-8"
  end

  def sprints
    @status_filter = Sprint::STATUSES.include?(params[:status]) ? params[:status] : ""
    if current_project
      scope = current_project.sprints.order(created_at: :desc)
      scope = scope.where(status: @status_filter) if @status_filter.present?
      @sprints = scope
    else
      @sprints = []
    end
  end

  def labels
    @query = params[:q].to_s.strip
    @unused_only = params[:unused] == "1"
    if current_project
      scope = current_project.labels.includes(:issues).order(:name).to_a
      scope = scope.select { |l| l.name.downcase.include?(@query.downcase) } if @query.present?
      scope = scope.select { |l| l.issues.empty? } if @unused_only
      @labels = scope
    else
      @labels = []
    end
  end

  def purge_unused_labels
    return redirect_to web_labels_path, alert: "Select a project first." unless current_project

    unused = current_project.labels.left_joins(:issue_labels).where(issue_labels: { id: nil })
    count = unused.count
    unused.destroy_all
    redirect_to web_labels_path, notice: "Removed #{count} unused label(s)."
  end

  def create_label
    return redirect_to web_labels_path, alert: "Select a project first." unless current_project

    current_project.labels.create!(name: params[:name], color: params[:color].presence || "#3b82f6")
    redirect_to web_labels_path, notice: "Label created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_labels_path, alert: e.message
  end

  def update_label
    return redirect_to web_labels_path, alert: "Select a project first." unless current_project

    label = current_project.labels.find(params[:id])
    label.update!(name: params[:name], color: params[:color].presence || label.color)
    redirect_to web_labels_path, notice: "Updated label '#{label.name}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_labels_path, alert: e.message
  end

  def seed_default_labels
    return redirect_to web_labels_path, alert: "Select a project first." unless current_project

    defaults = [
      [ "Bug", "#ef4444" ],
      [ "Feature", "#3b82f6" ],
      [ "Urgent", "#f97316" ],
      [ "Security", "#a855f7" ],
      [ "UI/UX", "#ec4899" ],
      [ "Backend", "#14b8a6" ],
      [ "Performance", "#eab308" ],
      [ "Docs", "#64748b" ]
    ]

    added = 0
    defaults.each do |name, color|
      next if current_project.labels.exists?([ "LOWER(name) = ?", name.downcase ])

      current_project.labels.create!(name: name, color: color)
      added += 1
    end

    msg = added.positive? ? "Seeded #{added} standard labels." : "All standard labels already exist in this project."
    redirect_to web_labels_path, notice: msg
  end

  def destroy_label
    label = current_project.labels.find(params[:id])
    label.destroy
    redirect_to web_labels_path, notice: "Label deleted."
  end

  def notifications
    @filter = params[:filter] == "unread" ? "unread" : "all"
    base = current_user.notifications.includes(:notifiable).recent
    @read_count = current_user.notifications.where.not(read_at: nil).count
    @notifications = @filter == "unread" ? base.unread : base.limit(100)
  end

  def mark_notification_read
    notification = current_user.notifications.find(params[:id])
    notification.mark_as_read!
    redirect_to web_notifications_path(filter: params[:filter]), notice: "Marked as read."
  end

  def mark_all_notifications_read
    current_user.notifications.unread.update_all(read_at: Time.current)
    redirect_to web_notifications_path, notice: "All notifications marked as read."
  end

  def destroy_notification
    current_user.notifications.find(params[:id]).destroy
    redirect_to web_notifications_path(filter: params[:filter]), notice: "Notification deleted."
  end

  def clear_read_notifications
    deleted = current_user.notifications.where.not(read_at: nil).delete_all
    redirect_to web_notifications_path, notice: "Cleared #{deleted} read notifications."
  end

  def team
    @query = params[:q].to_s.strip
    @role_filter = TeamMember::ROLES.include?(params[:role]) ? params[:role] : ""
    if current_team
      members = current_team.team_members.includes(:user).order(:created_at).to_a
      if @query.present?
        q_down = @query.downcase
        members = members.select { |m| m.user.name.downcase.include?(q_down) || m.user.email.downcase.include?(q_down) }
      end
      members = members.select { |m| m.role == @role_filter } if @role_filter.present?
      @members = members
      @invitations = current_team.team_invitations.pending.order(created_at: :desc)
    else
      @members = []
      @invitations = []
    end
  end

  def export_team_csv
    return redirect_to web_team_path, alert: "Create a team first." unless current_team

    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "Name", "Email", "Role", "Joined At" ].map(&escape).join(",") ]
    current_team.team_members.includes(:user).order(:created_at).each do |m|
      rows << [ m.user.name, m.user.email, m.role, m.created_at.to_date ].map(&escape).join(",")
    end
    send_data "#{rows.join("\n")}\n", filename: "#{current_team.name.parameterize.presence || 'team'}-roster.csv", type: "text/csv; charset=utf-8"
  end

  def destroy_invitation
    return redirect_to web_team_path, alert: "Create a team first." unless current_team

    current_team.team_invitations.find(params[:id]).destroy
    redirect_to web_team_path, notice: "Invitation revoked."
  end

  def invite_member
    return redirect_to web_team_path, alert: "Create a team first." unless current_team

    user = User.find_by(email: params[:email].to_s.downcase.strip)
    return redirect_to web_team_path, alert: "No user found with that email. Use Invite Token below instead." unless user

    current_team.team_members.create!(user: user, role: params[:role].presence || "developer")
    redirect_to web_team_path, notice: "Added #{user.name} to #{current_team.name}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_team_path, alert: e.message
  end

  def update_member_role
    member = current_team.team_members.find(params[:id])
    member.update!(role: params[:role])
    redirect_to web_team_path, notice: "Updated role for #{member.user.name}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_team_path, alert: e.message
  end

  def remove_member
    member = current_team.team_members.find(params[:id])
    return redirect_to web_team_path, alert: "Cannot remove the team owner." if member.user_id == current_team.owner_id

    member.destroy
    redirect_to web_team_path, notice: "Member removed."
  end

  def create_invitation
    return redirect_to web_team_path, alert: "Create a team first." unless current_team

    inv = current_team.team_invitations.create!(
      invited_by: current_user,
      email: params[:email],
      role: params[:role].presence || "developer"
    )
    if ENV["GMAIL_USERNAME"].present? && ENV["GMAIL_PASSWORD"].present?
      begin
        NotificationMailer.team_invitation(inv).deliver_now
      rescue StandardError => e
        Rails.logger.warn("[TeamInvitation] Email delivery skipped: #{e.message}")
      end
    end
    redirect_to web_team_path, notice: "Invitation created! Token: #{inv.token}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_team_path, alert: e.message
  end

  def accept_invitation
    inv = TeamInvitation.find_by(token: params[:token].to_s.strip)
    return redirect_to web_team_path, alert: "Invalid invitation token." unless inv

    inv.accept!(current_user)
    session[:team_id] = inv.team_id
    redirect_to root_path, notice: "Joined team '#{inv.team.name}'!"
  rescue ExceptionHandler::ForbiddenError => e
    redirect_to web_team_path, alert: e.message
  end

  def templates
    @templates = current_project ? current_project.issue_templates.order(:name) : []
  end

  def create_template
    return redirect_to web_templates_path, alert: "Select a project first." unless current_project

    current_project.issue_templates.create!(
      name: params[:name],
      title_prefix: params[:title_prefix],
      description_template: params[:description_template],
      default_priority: params[:default_priority].presence || "medium"
    )
    redirect_to web_templates_path, notice: "Template created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_templates_path, alert: e.message
  end

  def destroy_template
    current_project.issue_templates.find(params[:id]).destroy
    redirect_to web_templates_path, notice: "Template deleted."
  end

  def clone_template
    return redirect_to web_templates_path, alert: "Select a project first." unless current_project

    tpl = current_project.issue_templates.find(params[:id])
    copy = current_project.issue_templates.create!(
      name: "#{tpl.name} (Copy)",
      title_prefix: tpl.title_prefix,
      description_template: tpl.description_template,
      default_priority: tpl.default_priority
    )
    redirect_to web_templates_path, notice: "Cloned template '#{copy.name}'."
  end

  def export_templates_json
    return redirect_to web_templates_path, alert: "Select a project first." unless current_project

    payload = current_project.issue_templates.order(:name).map do |t|
      { name: t.name, title_prefix: t.title_prefix, default_priority: t.default_priority, description_template: t.description_template }
    end
    send_data JSON.pretty_generate(payload), filename: "#{current_project.name.parameterize.presence || 'project'}-templates.json", type: "application/json; charset=utf-8"
  end

  def update_template
    return redirect_to web_templates_path, alert: "Select a project first." unless current_project

    tpl = current_project.issue_templates.find(params[:id])
    tpl.update!(
      name: params[:name],
      title_prefix: params[:title_prefix],
      description_template: params[:description_template],
      default_priority: params[:default_priority].presence || "medium"
    )
    redirect_to web_templates_path, notice: "Updated template '#{tpl.name}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_templates_path, alert: e.message
  end

  def seed_default_templates
    return redirect_to web_templates_path, alert: "Select a project first." unless current_project

    presets = [
      { name: "Bug Report", title_prefix: "[BUG] ", default_priority: "high", description_template: "## Steps to Reproduce\n1. \n2. \n\n## Expected vs Actual\n- Expected: \n- Actual: " },
      { name: "Feature Request", title_prefix: "[FEAT] ", default_priority: "medium", description_template: "## Problem Statement\n\n## Acceptance Criteria\n- [ ] " },
      { name: "Security Incident", title_prefix: "[SEC] ", default_priority: "critical", description_template: "## Affected Surface\n\n## Mitigation Plan\n" },
      { name: "Performance Regression", title_prefix: "[PERF] ", default_priority: "high", description_template: "## Endpoint or View\n\n## Measured Latency / Bottleneck\n" }
    ]
    added = 0
    presets.each do |preset|
      next if current_project.issue_templates.where("LOWER(name) = ?", preset[:name].downcase).exists?

      current_project.issue_templates.create!(preset)
      added += 1
    end
    redirect_to web_templates_path, notice: added.positive? ? "Added #{added} starter template(s)!" : "All starter templates already exist."
  end

  def saved_views
    return unless current_project

    @my_filters = current_project.saved_filters.where(user_id: current_user.id).order(:name)
    @shared_filters = current_project.saved_filters.where(shared: true).where.not(user_id: current_user.id).includes(:user).order(:name)
    @labels = current_project.labels.order(:name)
    @sprints = current_project.sprints.order(created_at: :desc)
    @team_users = current_team ? current_team.users.order(:name) : []
  end

  def create_saved_filter
    return redirect_to root_path, alert: "Select a project first." unless current_project

    criteria = {
      q: params[:q],
      priority: params[:priority],
      label_id: params[:label_id],
      sprint_id: params[:sprint_id],
      assignee_id: params[:assignee_id],
      sort: params[:sort]
    }.compact_blank

    current_project.saved_filters.create!(
      user: current_user,
      name: params[:name],
      query_params: criteria,
      shared: params[:shared] == "1"
    )

    if params[:return_to] == "saved_views"
      redirect_to web_saved_views_path, notice: "Saved view '#{params[:name]}' created."
    else
      redirect_to web_board_path(criteria), notice: "Filter saved."
    end
  rescue ActiveRecord::RecordInvalid => e
    redirect_back fallback_location: web_board_path, alert: e.message
  end

  def toggle_saved_filter_share
    return redirect_to web_saved_views_path, alert: "Select a project first." unless current_project

    filter = current_project.saved_filters.where(user_id: current_user.id).find(params[:id])
    filter.update!(shared: !filter.shared)
    status_label = filter.shared? ? "shared with team" : "set to private"
    redirect_to web_saved_views_path, notice: "View '#{filter.name}' is now #{status_label}."
  end

  def clone_saved_filter
    return redirect_to web_saved_views_path, alert: "Select a project first." unless current_project

    source = current_project.saved_filters.visible_to(current_user).find(params[:id])
    copy = current_project.saved_filters.create!(
      user: current_user,
      name: "#{source.name} (Copy)",
      query_params: source.query_params,
      shared: false
    )
    redirect_to web_saved_views_path, notice: "Cloned view '#{copy.name}'."
  end

  def destroy_saved_filter
    filter = current_project.saved_filters.where(user_id: current_user.id).find(params[:id])
    filter.destroy
    redirect_back fallback_location: web_board_path, notice: "Saved view deleted."
  end

  def export_csv
    return redirect_to root_path, alert: "Select a project first." unless current_project

    issues = current_project.issues.includes(:column, :assignee, :sprint, :labels, :worklogs)
    headers = %w[id title column priority assignee sprint labels due_date logged_minutes created_at]
    rows = issues.map do |i|
      [
        i.id, i.title, i.column.name, i.priority, i.assignee&.email,
        i.sprint&.name, i.labels.map(&:name).join("|"), i.due_date&.iso8601,
        i.worklogs.sum(&:minutes), i.created_at.iso8601
      ]
    end
    csv_data = CsvBuilder.generate(headers: headers, rows: rows)

    send_data csv_data, filename: "project-#{current_project.id}-issues.csv", type: "text/csv; charset=utf-8"
  end

  def webhooks
    @webhooks = current_project ? current_project.webhooks.order(created_at: :desc) : []
    if params[:sig_secret].present? || params[:sig_payload].present?
      tester = WebhookSignatureTester.new(secret: params[:sig_secret], payload: params[:sig_payload])
      @sig_result = tester.call
      @sig_valid = params[:sig_provided].present? ? tester.valid_signature?(params[:sig_provided]) : nil
    end
    if params[:sim_hook_id].present? && current_project
      hook = current_project.webhooks.find_by(id: params[:sim_hook_id])
      @sim_result = WebhookPayloadSimulator.new(webhook: hook, event: params[:sim_event].presence || "issue.created").call if hook
    end
  end

  def simulate_webhook
    redirect_to web_webhooks_path(sim_hook_id: params[:id], sim_event: params[:event])
  end

  def verify_webhook_signature
    redirect_to web_webhooks_path(sig_secret: params[:secret], sig_payload: params[:payload], sig_provided: params[:provided])
  end

  def create_webhook
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    events = Array(params[:events]).reject(&:blank?)
    events = [ "issue.created", "issue.moved" ] if events.empty?
    hook = current_project.webhooks.create!(url: params[:url], events: events)
    redirect_to web_webhooks_path, notice: "Webhook created! Signing secret (save now): #{hook.secret}"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_webhooks_path, alert: e.message
  end

  def destroy_webhook
    current_project.webhooks.find(params[:id]).destroy
    redirect_to web_webhooks_path, notice: "Webhook deleted."
  end

  def toggle_webhook
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    hook = current_project.webhooks.find(params[:id])
    hook.update!(active: !hook.active?)
    redirect_to web_webhooks_path, notice: "Webhook #{hook.active? ? 'activated' : 'paused'}."
  end

  def rotate_webhook_secret
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    hook = current_project.webhooks.find(params[:id])
    hook.update!(secret: SecureRandom.hex(24))
    redirect_to web_webhooks_path, notice: "Rotated HMAC signing secret for webhook ##{hook.id}."
  end

  def pause_all_webhooks
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    count = current_project.webhooks.where(active: true).update_all(active: false, updated_at: Time.current)
    redirect_to web_webhooks_path, notice: "Paused #{count} active webhook(s)."
  end

  def resume_all_webhooks
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    count = current_project.webhooks.where(active: false).update_all(active: true, updated_at: Time.current)
    redirect_to web_webhooks_path, notice: "Resumed #{count} paused webhook(s)."
  end

  def test_webhook
    return redirect_to web_webhooks_path, alert: "Select a project first." unless current_project

    hook = current_project.webhooks.find(params[:id])
    return redirect_to web_webhooks_path, alert: "Resume this webhook before sending a test ping." unless hook.active?

    DeliverWebhookJob.perform_later(
      hook.id,
      "webhook.ping",
      { project_id: current_project.id, project_name: current_project.name, triggered_by: current_user.email }
    )
    redirect_to web_webhooks_path, notice: "Queued signed webhook.ping delivery to #{hook.url}."
  end

  def admin
    return redirect_to root_path, alert: "Admin access required." unless current_user.admin?

    @query = params[:q].to_s.strip
    @stats = {
      users: User.count,
      teams: Team.count,
      projects: Project.count,
      issues: Issue.count
    }
    scope = User.order(created_at: :desc)
    if @query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
      scope = scope.where("name ILIKE :q OR email ILIKE :q", q: pattern)
    end
    @users = scope
  end

  def admin_toggle_ban
    return redirect_to root_path, alert: "Admin access required." unless current_user.admin?

    user = User.find(params[:id])
    user.update!(banned: !user.banned?)
    redirect_to web_admin_path, notice: "#{user.email} is now #{user.banned? ? 'banned' : 'active'}."
  end

  def admin_make_admin
    return redirect_to root_path, alert: "Admin access required." unless current_user.admin?

    user = User.find(params[:id])
    user.update!(admin: true)
    redirect_to web_admin_path, notice: "#{user.email} is now an admin."
  end

  def toggle_theme
    session[:theme] = session[:theme] == "light" ? "dark" : "light"
    redirect_back fallback_location: root_path
  end

  def create_sprint
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    current_project.sprints.create!(
      name: params[:name],
      goal: params[:goal],
      starts_at: params[:starts_at].presence,
      ends_at: params[:ends_at].presence
    )
    redirect_to web_sprints_path, notice: "Sprint created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_sprints_path, alert: e.message
  end

  def destroy_sprint
    return redirect_to web_sprints_path, alert: "Select a project first." unless current_project

    current_project.sprints.find(params[:id]).destroy
    redirect_to web_sprints_path, notice: "Sprint deleted."
  end

  def start_sprint
    sprint = current_project.sprints.find(params[:id])
    sprint.start!
    redirect_to web_sprints_path, notice: "Sprint started."
  end

  def complete_sprint
    sprint = current_project.sprints.find(params[:id])
    sprint.complete!
    redirect_to web_sprints_path, notice: "Sprint completed."
  end

  def analytics
    return unless current_project

    issues = current_project.issues.unscope(:order)
    @total_issues = issues.count
    @overdue_issues = issues.where("due_date < ?", Time.current).count
    @unassigned_issues = issues.where(assignee_id: nil).count
    @total_minutes = Worklog.joins(:issue).where(issues: { id: issues.select(:id) }).sum(:minutes)
    @by_column = current_project.columns.includes(:issues).map { |c| [ c.name, c.issues.size ] }
    @by_priority = Issue::PRIORITIES.map { |p| [ p, issues.where(priority: p).count ] }
  end

  def profile
    @memberships = current_user.team_members.includes(:team).order(:role)
    @assigned_count = Issue.where(assignee_id: current_user.id).count
    @comments_count = current_user.comments.count
    @bookmarks_count = current_user.bookmarks.count
    @logged_minutes = Worklog.where(user_id: current_user.id).sum(:minutes)
    @recent_activities = Activity.where(user_id: current_user.id).includes(:issue).recent.limit(8)
  end

  def update_profile
    current_user.update!(name: params[:name], email: params[:email])
    redirect_to web_profile_path, notice: "Profile updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_profile_path, alert: e.message
  end

  def upload_avatar
    return redirect_to web_profile_path, alert: "Please choose an image file." if params[:avatar].blank?

    current_user.avatar.attach(params[:avatar])
    if current_user.valid?
      redirect_to web_profile_path, notice: "Profile photo updated!"
    else
      current_user.avatar.purge
      redirect_to web_profile_path, alert: current_user.errors.full_messages.to_sentence
    end
  end

  def remove_avatar
    current_user.avatar.purge if current_user.avatar.attached?
    redirect_to web_profile_path, notice: "Profile photo removed."
  end

  def export_my_data
    payload = {
      exported_at: Time.current.iso8601,
      profile: { id: current_user.id, name: current_user.name, email: current_user.email, admin: current_user.admin?, created_at: current_user.created_at.iso8601 },
      teams: current_user.team_members.includes(:team).map { |tm| { name: tm.team.name, role: tm.role } },
      assigned_issues: Issue.where(assignee_id: current_user.id).includes(:column).map { |i| { id: i.id, title: i.title, priority: i.priority, column: i.column.name } },
      worklogs: Worklog.where(user_id: current_user.id).recent.map { |w| { issue_id: w.issue_id, minutes: w.minutes, note: w.note, logged_at: w.logged_at&.iso8601 } }
    }
    send_data JSON.pretty_generate(payload),
              filename: "bugtrackr-my-data-#{Date.current}.json",
              type: "application/json; charset=utf-8"
  end

  def export_my_worklogs_csv
    logs = Worklog.where(user_id: current_user.id).includes(issue: { column: :project }).recent
    escape = ->(val) { "\"#{val.to_s.gsub('"', '""')}\"" }
    rows = [ [ "Date", "Project", "Issue ID", "Issue Title", "Minutes", "Note" ].map(&escape).join(",") ]
    logs.each do |w|
      rows << [ w.logged_at&.to_date || w.created_at.to_date, w.issue.column.project.name, w.issue_id, w.issue.title, w.minutes, w.note ].map(&escape).join(",")
    end
    send_data "#{rows.join("\n")}\n", filename: "bugtrackr-my-worklogs-#{Date.current}.csv", type: "text/csv; charset=utf-8"
  end

  def generate_api_token
    token = JsonWebToken.encode({ user_id: current_user.id }, 24.hours.from_now)
    redirect_to web_profile_path(api_token: token), notice: "Generated 24h JWT API token."
  end

  def update_password
    unless current_user.authenticate(params[:current_password])
      return redirect_to web_profile_path, alert: "Current password is incorrect."
    end

    current_user.update!(password: params[:password], password_confirmation: params[:password_confirmation])
    redirect_to web_profile_path, notice: "Password updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_profile_path, alert: e.message
  end
end
