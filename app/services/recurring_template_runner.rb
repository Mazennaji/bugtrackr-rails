class RecurringTemplateRunner
  CADENCES = %w[Daily Weekly Sprint Monthly].freeze

  def initialize(project:)
    @project = project
  end

  def call
    templates = @project.issue_templates.order(:name).to_a
    columns = @project.columns.order(:position).to_a
    sprints = @project.sprints.where.not(status: "completed").order(created_at: :desc).to_a
    recent_runs = Activity.joins(issue: :column)
                          .where(columns: { project_id: @project.id }, action: "created")
                          .includes(:user, :issue)
                          .recent
                          .limit(40)
                          .select { |a| (a.metadata || {}).key?("recurring_cadence") }

    {
      templates: templates,
      columns: columns,
      sprints: sprints,
      cadences: CADENCES,
      recent_runs: recent_runs.first(12)
    }
  end

  def spawn_from_template!(template:, column:, actor:, cadence: "Weekly", sprint: nil, count: 1, assignee: nil)
    safe_cadence = CADENCES.include?(cadence.to_s) ? cadence.to_s : "Weekly"
    batch_size = count.to_i.clamp(1, 5)
    stamp = Date.current.strftime("%b %d")
    created = []

    ActiveRecord::Base.transaction do
      batch_size.times do |idx|
        suffix = batch_size > 1 ? " (#{safe_cadence} #{stamp} ##{idx + 1})" : " (#{safe_cadence} #{stamp})"
        title_base = template.title_prefix.to_s.strip
        full_title = title_base.present? ? "#{title_base} #{template.name}#{suffix}" : "#{template.name}#{suffix}"

        issue = column.issues.create!(
          title: full_title.squish,
          description: template.description_template,
          priority: template.default_priority.presence || "medium",
          sprint: sprint,
          assignee: assignee,
          due_date: cadence_due_date(safe_cadence, idx)
        )

        issue.record_activity!(
          user: actor,
          action: "created",
          metadata: { recurring_cadence: safe_cadence, template: template.name }
        )
        created << issue
      end
    end

    created
  end

  private

  def cadence_due_date(cadence, offset_index)
    case cadence
    when "Daily" then (1 + offset_index).days.from_now
    when "Weekly" then (7 * (offset_index + 1)).days.from_now
    when "Sprint" then (14 * (offset_index + 1)).days.from_now
    else (30 * (offset_index + 1)).days.from_now
    end
  end
end
