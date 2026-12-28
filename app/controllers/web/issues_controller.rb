class Web::IssuesController < Web::BaseController
  before_action :require_project!
  before_action :set_issue, except: [ :new, :create ]

  def new
    @columns = current_project.columns
    @sprints = current_project.sprints.order(created_at: :desc)
    @templates = current_project.issue_templates.order(:name)
    @team_users = current_team ? current_team.users.order(:name) : []
    @labels = current_project.labels.order(:name)
    @selected_column_id = params[:column_id].presence&.to_i

    template = params[:template_id].present? ? current_project.issue_templates.find_by(id: params[:template_id]) : nil
    @issue = Issue.new(
      title: template&.title_prefix,
      description: template&.description_template,
      priority: template&.default_priority || "medium",
      due_date: params[:due_date].present? ? params[:due_date] : nil
    )
  end

  def create
    column = current_project.columns.find(params[:column_id])
    attrs = issue_params.to_h
    if params[:assignee_id].present? && current_team
      member_user = current_team.users.find_by(id: params[:assignee_id])
      attrs[:assignee_id] = member_user.id if member_user
    end

    issue = column.issues.create!(attrs)

    if params[:label_ids].is_a?(Array)
      valid_labels = current_project.labels.where(id: params[:label_ids])
      issue.labels = valid_labels if valid_labels.any?
    end

    subtask_titles = params[:subtask_lines].to_s.lines.map(&:strip).reject(&:blank?)
    subtask_titles.each_with_index do |st_title, idx|
      issue.subtasks.create!(title: st_title, position: idx + 1)
    end

    issue.record_activity!(user: current_user, action: "created", metadata: { column: column.name })
    redirect_to web_issue_path(issue), notice: "Issue ##{issue.id} '#{issue.title}' created!"
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.message
    @columns = current_project.columns
    @sprints = current_project.sprints.order(created_at: :desc)
    @templates = current_project.issue_templates.order(:name)
    @team_users = current_team ? current_team.users.order(:name) : []
    @labels = current_project.labels.order(:name)
    @selected_column_id = params[:column_id].presence&.to_i
    @issue = Issue.new(issue_params)
    render :new, status: :unprocessable_entity
  end

  def show
    @columns = current_project.columns
    @sprints = current_project.sprints.order(created_at: :desc)
    @team_users = current_team ? current_team.users.order(:name) : []
    @comments = @issue.comments.includes(:user, :reactions).order(created_at: :asc)
    @subtasks = @issue.subtasks
    @worklogs = @issue.worklogs.includes(:user).recent
    @activities = @issue.activities.includes(:user).recent
    @is_watching = @issue.issue_watchers.exists?(user_id: current_user.id)
    @is_bookmarked = current_user.bookmarks.exists?(issue_id: @issue.id)
    @available_labels = current_project.labels.where.not(id: @issue.label_ids).order(:name)
    @project_issues = current_project.issues.where.not(id: @issue.id).order(:id)
    @prev_issue = current_project.issues.where("issues.id < ?", @issue.id).reorder(id: :desc).first
    @next_issue = current_project.issues.where("issues.id > ?", @issue.id).reorder(id: :asc).first
    @similar_issues = SimilarIssuesFinder.new(issue: @issue).call
    @git_helper = IssueGitHelper.new(issue: @issue).call
  end

  def export_md
    lines = [
      "# Issue ##{@issue.id}: #{@issue.title}",
      "",
      "- **Project:** #{current_project.name}",
      "- **Stage:** #{@issue.column.name}",
      "- **Priority:** #{@issue.priority || 'none'}",
      "- **Assignee:** #{@issue.assignee&.name || 'Unassigned'}",
      "- **Sprint:** #{@issue.sprint&.name || 'None'}",
      "- **Due Date:** #{@issue.due_date&.strftime('%Y-%m-%d %H:%M') || 'None'}",
      "- **Labels:** #{@issue.labels.map(&:name).join(', ').presence || 'None'}",
      "",
      "## Description",
      @issue.description.presence || "No description provided.",
      ""
    ]
    if @issue.subtasks.any?
      lines << "## Subtasks"
      @issue.subtasks.each { |st| lines << "- [#{st.completed? ? 'x' : ' '}] #{st.title}" }
      lines << ""
    end
    if @issue.comments.any?
      lines << "## Comments"
      @issue.comments.includes(:user).order(created_at: :asc).each do |c|
        lines << "- **#{c.user.name}** (#{c.created_at.strftime('%Y-%m-%d %H:%M')}): #{c.body}"
      end
    end
    send_data lines.join("\n"),
              filename: "issue-#{@issue.id}-#{@issue.title.parameterize.presence || 'spec'}.md",
              type: "text/markdown; charset=utf-8"
  end

  def update
    attrs = issue_params.to_h
    if params.key?(:assignee_id)
      attrs[:assignee_id] = params[:assignee_id].present? && current_team ? current_team.users.find(params[:assignee_id]).id : nil
    end
    @issue.update!(attrs)
    @issue.record_activity!(user: current_user, action: "updated", metadata: { changes: @issue.saved_changes.except("updated_at") })
    redirect_to web_issue_path(@issue), notice: "Issue updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def move
    from_col = @issue.column.name
    new_col = current_project.columns.find(params[:column_id])
    @issue.update!(column: new_col)
    @issue.record_activity!(user: current_user, action: "moved", metadata: { from: from_col, to: new_col.name })
    respond_to do |format|
      format.json { render json: { ok: true, issue_id: @issue.id, column_id: new_col.id, column_name: new_col.name } }
      format.html { redirect_back fallback_location: root_path, notice: "Moved to #{new_col.name}." }
    end
  end

  def clone
    copy = ActiveRecord::Base.transaction do
      dup = @issue.column.issues.create!(
        title: "#{@issue.title} (Copy)",
        description: @issue.description,
        priority: @issue.priority,
        due_date: @issue.due_date,
        sprint_id: @issue.sprint_id
      )
      @issue.labels.each { |l| dup.issue_labels.create!(label: l) }
      @issue.subtasks.each { |st| dup.subtasks.create!(title: st.title, position: st.position, completed: false) }
      dup.record_activity!(user: current_user, action: "created", metadata: { cloned_from_id: @issue.id })
      dup
    end
    redirect_to web_issue_path(copy), notice: "Cloned into Issue ##{copy.id}."
  end

  def destroy
    @issue.destroy
    redirect_to root_path, notice: "Issue deleted."
  end

  def create_comment
    comment = @issue.comments.create!(body: params[:body], user: current_user)
    @issue.record_activity!(user: current_user, action: "commented", metadata: { comment_id: comment.id })
    NotifyMentionsJob.perform_later(comment.id)
    redirect_to web_issue_path(@issue), notice: "Comment added."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def create_subtask
    pos = @issue.subtasks.count + 1
    @issue.subtasks.create!(title: params[:title], position: pos)
    redirect_to web_issue_path(@issue), notice: "Subtask added."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def toggle_subtask
    subtask = @issue.subtasks.find(params[:subtask_id])
    subtask.toggle!
    redirect_to web_issue_path(@issue)
  end

  def destroy_subtask
    @issue.subtasks.find(params[:subtask_id]).destroy
    redirect_to web_issue_path(@issue), notice: "Subtask deleted."
  end

  def destroy_comment
    comment = @issue.comments.find(params[:comment_id])
    if comment.user_id == current_user.id || current_user.admin?
      comment.destroy
      redirect_to web_issue_path(@issue), notice: "Comment deleted."
    else
      redirect_to web_issue_path(@issue), alert: "You can only delete your own comments."
    end
  end

  def create_worklog
    @issue.worklogs.create!(user: current_user, minutes: params[:minutes], note: params[:note])
    redirect_to web_issue_path(@issue), notice: "Time logged."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def destroy_worklog
    worklog = @issue.worklogs.find(params[:worklog_id])
    if worklog.user_id == current_user.id || current_user.admin?
      worklog.destroy
      redirect_to web_issue_path(@issue), notice: "Worklog entry deleted."
    else
      redirect_to web_issue_path(@issue), alert: "You can only delete your own worklogs."
    end
  end

  def toggle_watch
    existing = @issue.issue_watchers.find_by(user_id: current_user.id)
    if existing
      existing.destroy
      redirect_to web_issue_path(@issue), notice: "Stopped watching."
    else
      @issue.issue_watchers.create!(user: current_user)
      redirect_to web_issue_path(@issue), notice: "Watching issue."
    end
  end

  def toggle_bookmark
    existing = current_user.bookmarks.find_by(issue_id: @issue.id)
    if existing
      existing.destroy
      redirect_to web_issue_path(@issue), notice: "Bookmark removed."
    else
      current_user.bookmarks.create!(issue: @issue)
      redirect_to web_issue_path(@issue), notice: "Issue bookmarked."
    end
  end

  def add_label
    label = current_project.labels.find(params[:label_id])
    @issue.issue_labels.find_or_create_by!(label: label)
    redirect_to web_issue_path(@issue), notice: "Label '#{label.name}' added."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def remove_label
    @issue.issue_labels.find_by!(label_id: params[:label_id]).destroy
    redirect_to web_issue_path(@issue), notice: "Label removed."
  end

  def upload_attachment
    return redirect_to web_issue_path(@issue), alert: "Please choose a file." if params[:file].blank?

    @issue.attachments.attach(params[:file])
    if @issue.valid?
      redirect_to web_issue_path(@issue), notice: "File attached."
    else
      @issue.attachments.last&.purge
      redirect_to web_issue_path(@issue), alert: @issue.errors.full_messages.to_sentence
    end
  end

  def destroy_attachment
    attachment = @issue.attachments.find(params[:attachment_id])
    attachment.purge
    redirect_to web_issue_path(@issue), notice: "Attachment deleted."
  end

  def add_dependency
    blocker = current_project.issues.find(params[:blocker_id])
    @issue.issue_dependencies.create!(blocker: blocker)
    redirect_to web_issue_path(@issue), notice: "Added blocker ##{blocker.id}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def remove_dependency
    @issue.issue_dependencies.find_by!(blocker_id: params[:blocker_id]).destroy
    redirect_to web_issue_path(@issue), notice: "Blocker removed."
  end

  def toggle_reaction
    comment = @issue.comments.find(params[:comment_id])
    existing = comment.reactions.find_by(user: current_user, emoji: params[:emoji])
    if existing
      existing.destroy
    else
      comment.reactions.create!(user: current_user, emoji: params[:emoji])
    end
    redirect_to web_issue_path(@issue)
  rescue ActiveRecord::RecordInvalid => e
    redirect_to web_issue_path(@issue), alert: e.message
  end

  def export_json
    payload = {
      id: @issue.id,
      title: @issue.title,
      description: @issue.description,
      priority: @issue.priority,
      stage: @issue.column.name,
      assignee: @issue.assignee&.name,
      sprint: @issue.sprint&.name,
      due_date: @issue.due_date&.iso8601,
      labels: @issue.labels.map(&:name),
      subtasks: @issue.subtasks.map { |s| { title: s.title, completed: s.completed } },
      comments: @issue.comments.includes(:user).order(created_at: :asc).map { |c| { author: c.user.name, body: c.body, created_at: c.created_at.iso8601 } },
      worklogs_minutes: @issue.worklogs.sum(:minutes)
    }
    send_data JSON.pretty_generate(payload),
              filename: "issue-#{@issue.id}.json",
              type: "application/json; charset=utf-8"
  end

  def assign_me
    if @issue.assignee_id == current_user.id
      @issue.update!(assignee_id: nil)
      @issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee_id: nil })
      redirect_to web_issue_path(@issue), notice: "Issue unassigned."
    else
      @issue.update!(assignee_id: current_user.id)
      @issue.record_activity!(user: current_user, action: "assigned", metadata: { assignee_id: current_user.id })
      redirect_to web_issue_path(@issue), notice: "Assigned ##{@issue.id} to you."
    end
  end

  def mark_done
    done_col = current_project.columns.order(:position).last
    return redirect_to web_issue_path(@issue), alert: "No columns found." unless done_col

    @issue.update!(column: done_col)
    @issue.record_activity!(user: current_user, action: "moved", metadata: { to: done_col.name })
    redirect_to web_issue_path(@issue), notice: "Marked ##{@issue.id} as #{done_col.name}."
  end

  def quick_priority
    prio = params[:priority].to_s
    return redirect_to web_issue_path(@issue), alert: "Invalid priority." unless Issue::PRIORITIES.include?(prio)

    @issue.update!(priority: prio)
    @issue.record_activity!(user: current_user, action: "updated", metadata: { field: "priority", to: prio })
    redirect_to web_issue_path(@issue), notice: "Priority updated to #{prio}."
  end

  def complete_all_subtasks
    count = @issue.subtasks.where(completed: false).update_all(completed: true)
    redirect_to web_issue_path(@issue), notice: "Completed #{count} subtask(s)."
  end

  def clear_completed_subtasks
    count = @issue.subtasks.where(completed: true).delete_all
    redirect_to web_issue_path(@issue), notice: "Cleared #{count} completed subtask(s)."
  end

  def quick_due
    preset = params[:preset].to_s
    new_date = case preset
    when "today" then Time.current.end_of_day
    when "3days" then 3.days.from_now.end_of_day
    when "next_week" then 7.days.from_now.end_of_day
    when "clear" then nil
    else
      return redirect_to web_issue_path(@issue), alert: "Invalid due date preset."
    end
    @issue.update!(due_date: new_date)
    redirect_to web_issue_path(@issue), notice: new_date ? "Due date set to #{new_date.to_date}." : "Due date cleared."
  end

  def advance_stage
    cols = current_project.columns.order(:position).to_a
    idx = cols.index { |c| c.id == @issue.column_id }
    return redirect_to web_issue_path(@issue), alert: "Column not found." unless idx

    offset = params[:direction] == "prev" ? -1 : 1
    target = cols[idx + offset]
    return redirect_to web_issue_path(@issue), alert: "Already at edge stage." unless target

    @issue.update!(column: target)
    @issue.record_activity!(user: current_user, action: "moved", metadata: { to: target.name })
    redirect_to web_issue_path(@issue), notice: "Moved ##{@issue.id} to #{target.name}."
  end

  private

  def require_project!
    redirect_to root_path, alert: "Create a project first." unless current_project
  end

  def set_issue
    @issue = current_project.issues.find(params[:id])
  end

  def issue_params
    params.permit(:title, :description, :priority, :due_date, :sprint_id)
  end
end
