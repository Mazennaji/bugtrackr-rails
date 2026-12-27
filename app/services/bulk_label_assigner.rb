class BulkLabelAssigner
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.order(:name).to_a
    open_issues = @project.issues.includes(:column, :labels).reject { |i| done_column?(i.column) }
    {
      labels: labels,
      open_issues: open_issues
    }
  end

  def apply!(issue_ids:, label:, actor:)
    issues = @project.issues.where(id: issue_ids).to_a
    added = 0
    issues.each do |issue|
      next if issue.labels.exists?(label.id)

      issue.issue_labels.create!(label: label)
      issue.record_activity!(user: actor, action: "labeled", metadata: { label: label.name })
      added += 1
    end
    added
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
