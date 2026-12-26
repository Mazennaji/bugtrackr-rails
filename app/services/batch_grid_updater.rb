class BatchGridUpdater
  def initialize(project:, team:, actor:, rows_params:)
    @project = project
    @team = team
    @actor = actor
    @rows_params = rows_params || {}
  end

  def call
    valid_col_ids = @project.columns.pluck(:id).to_set
    valid_sprint_ids = @project.sprints.pluck(:id).to_set
    valid_user_ids = @team ? @team.users.pluck(:id).to_set : Set.new

    issues_by_id = @project.issues.where(id: @rows_params.keys.map(&:to_i)).index_by(&:id)
    updated_count = 0
    unchanged_count = 0

    ActiveRecord::Base.transaction do
      @rows_params.each do |raw_id, attrs|
        issue = issues_by_id[raw_id.to_i]
        next unless issue

        changes = build_changes(issue, attrs, valid_col_ids, valid_sprint_ids, valid_user_ids)
        if changes.empty?
          unchanged_count += 1
          next
        end

        prev_col_id = issue.column_id
        issue.update!(changes)
        action = changes.key?(:column_id) && changes[:column_id] != prev_col_id ? "moved" : "updated"
        issue.record_activity!(
          user: @actor,
          action: action,
          metadata: { grid_edit: true, fields: changes.keys.map(&:to_s).join(",") }
        )
        updated_count += 1
      end
    end

    { updated_count: updated_count, unchanged_count: unchanged_count }
  end

  private

  def build_changes(issue, attrs, valid_col_ids, valid_sprint_ids, valid_user_ids)
    updates = {}

    if attrs.key?(:title) || attrs.key?("title")
      new_title = (attrs[:title] || attrs["title"]).to_s.strip
      updates[:title] = new_title if new_title.present? && new_title != issue.title
    end

    if attrs.key?(:column_id) || attrs.key?("column_id")
      col_id = (attrs[:column_id] || attrs["column_id"]).to_i
      updates[:column_id] = col_id if valid_col_ids.include?(col_id) && col_id != issue.column_id
    end

    if attrs.key?(:priority) || attrs.key?("priority")
      prio = (attrs[:priority] || attrs["priority"]).to_s
      updates[:priority] = prio if Issue::PRIORITIES.include?(prio) && prio != issue.priority
    end

    if attrs.key?(:assignee_id) || attrs.key?("assignee_id")
      raw_uid = (attrs[:assignee_id] || attrs["assignee_id"]).to_s.strip
      new_uid = raw_uid.blank? ? nil : (valid_user_ids.include?(raw_uid.to_i) ? raw_uid.to_i : issue.assignee_id)
      updates[:assignee_id] = new_uid if new_uid != issue.assignee_id
    end

    if attrs.key?(:sprint_id) || attrs.key?("sprint_id")
      raw_sid = (attrs[:sprint_id] || attrs["sprint_id"]).to_s.strip
      new_sid = raw_sid.blank? ? nil : (valid_sprint_ids.include?(raw_sid.to_i) ? raw_sid.to_i : issue.sprint_id)
      updates[:sprint_id] = new_sid if new_sid != issue.sprint_id
    end

    if attrs.key?(:due_date) || attrs.key?("due_date")
      raw_due = (attrs[:due_date] || attrs["due_date"]).to_s.strip
      current_day = issue.due_date&.strftime("%Y-%m-%d").to_s
      if raw_due != current_day
        updates[:due_date] = raw_due.blank? ? nil : parse_due_day(raw_due, issue.due_date)
      end
    end

    updates
  end

  def parse_due_day(raw_due, fallback)
    Date.iso8601(raw_due).end_of_day
  rescue Date::Error
    fallback
  end
end
