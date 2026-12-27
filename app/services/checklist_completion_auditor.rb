class ChecklistCompletionAuditor
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    open_issues = @project.issues.where.not(column_id: done_col_id).includes(:subtasks).to_a

    total_subtasks = open_issues.sum { |i| i.subtasks.size }
    completed_subtasks = open_issues.sum { |i| i.subtasks.count(&:completed) }
    completion_pct = total_subtasks.positive? ? ((completed_subtasks.to_f / total_subtasks) * 100).round(1) : 100.0

    partial = open_issues.filter_map do |issue|
      total = issue.subtasks.size
      next if total.zero?

      done = issue.subtasks.count(&:completed)
      next if done == total

      { issue: issue, done: done, total: total, pct: ((done.to_f / total) * 100).round(1) }
    end

    {
      total_subtasks: total_subtasks,
      completed_subtasks: completed_subtasks,
      completion_pct: completion_pct,
      partial_issues: partial
    }
  end
end
