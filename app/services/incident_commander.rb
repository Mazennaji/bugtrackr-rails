class IncidentCommander
  STANDARD_PLAYBOOK_STEPS = [
    "Acknowledge incident and assess customer blast radius",
    "Deploy mitigation, hotfix, or safe rollback",
    "Verify recovery telemetry and error rates",
    "Document root cause and follow-up action items"
  ].freeze

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil

    critical_all = @project.issues
                           .where(priority: "critical")
                           .includes(:column, :assignee, :subtasks, :comments)
                           .to_a

    resolved, active = critical_all.partition { |i| done_col_id && i.column_id == done_col_id }

    active_rows = active.map do |issue|
      total_steps = issue.subtasks.size
      done_steps = issue.subtasks.count(&:completed?)
      elapsed_h = ((Time.current - issue.created_at) / 3600.0).round(1)
      stale_update_h = ((Time.current - issue.updated_at) / 3600.0).round(1)

      {
        issue: issue,
        elapsed_hours: elapsed_h,
        stale_update_hours: stale_update_h,
        checklist_done: done_steps,
        checklist_total: total_steps,
        checklist_pct: total_steps.positive? ? ((done_steps.to_f / total_steps) * 100).round : 0,
        comment_count: issue.comments.size
      }
    end.sort_by { |r| -r[:elapsed_hours] }

    mttr_hours = if resolved.any?
      avg = resolved.sum { |i| (i.updated_at - i.created_at) / 3600.0 } / resolved.size.to_f
      avg.round(1)
    else
      0.0
    end

    {
      active_count: active_rows.size,
      resolved_count: resolved.size,
      unowned_active_count: active_rows.count { |r| r[:issue].assignee_id.nil? },
      mttr_hours: mttr_hours,
      active_incidents: active_rows,
      recent_resolved: resolved.sort_by { |i| -i.updated_at.to_i }.first(8)
    }
  end

  def declare!(title:, summary:, lead_user:, actor:)
    columns = @project.columns.order(:position).to_a
    raise ArgumentError, "Project must have at least one column" if columns.empty?

    active_stage = columns.size >= 3 ? columns[1] : columns.first
    owner = lead_user || actor

    ActiveRecord::Base.transaction do
      incident = active_stage.issues.create!(
        title: "[INCIDENT] #{title.to_s.strip}",
        description: summary.to_s.strip.presence || "Critical incident declared from Incident War Room.",
        priority: "critical",
        assignee: owner,
        due_date: 4.hours.from_now
      )

      STANDARD_PLAYBOOK_STEPS.each_with_index do |step_title, idx|
        incident.subtasks.create!(title: step_title, position: idx + 1)
      end

      incident.issue_watchers.find_or_create_by!(user: actor)
      incident.issue_watchers.find_or_create_by!(user: owner) if owner
      incident.record_activity!(
        user: actor,
        action: "created",
        metadata: { incident: true, stage: active_stage.name, lead: owner&.name }
      )
      incident
    end
  end
end
