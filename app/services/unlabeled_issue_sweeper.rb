class UnlabeledIssueSweeper
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:)
    @project = project
  end

  def call
    unlabeled = @project.issues.includes(:column, :labels).reject { |i| done_column?(i.column) || i.labels.any? }
    labels = @project.labels.order(:name).to_a

    {
      unlabeled_count: unlabeled.size,
      unlabeled_issues: unlabeled,
      labels: labels
    }
  end

  def tag_selected!(issue_ids:, label:, actor:)
    issues = @project.issues.where(id: issue_ids).to_a
    tagged = 0
    issues.each do |issue|
      next if issue.labels.exists?(label.id)

      issue.issue_labels.create!(label: label)
      issue.record_activity!(user: actor, action: "labeled", metadata: { swept_label: label.name })
      tagged += 1
    end
    tagged
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end
end
