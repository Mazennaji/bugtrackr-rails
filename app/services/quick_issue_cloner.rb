class QuickIssueCloner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    issues = @project.issues.includes(:column, :labels, :subtasks).order(created_at: :desc).limit(25).to_a
    {
      issue_count: issues.size,
      issues: issues
    }
  end

  def clone!(source_issue, actor:)
    copy = source_issue.column.issues.create!(
      title: "[Copy] #{source_issue.title}".truncate(140),
      description: source_issue.description,
      priority: source_issue.priority,
      sprint: source_issue.sprint
    )
    source_issue.labels.each { |lbl| copy.issue_labels.create!(label: lbl) }
    source_issue.subtasks.each_with_index do |st, idx|
      copy.subtasks.create!(title: st.title, completed: false, position: idx + 1)
    end
    copy.record_activity!(user: actor, action: "created", metadata: { cloned_from_issue_id: source_issue.id })
    copy
  end
end
