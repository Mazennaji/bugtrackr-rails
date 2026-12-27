class CommentDensityAnalyzer
  def initialize(project:)
    @project = project
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    open_issues = @project.issues.where.not(column_id: done_col_id).includes(:comments, :assignee).to_a
    total_open = open_issues.size
    total_comments = open_issues.sum { |i| i.comments.size }
    avg_comments = total_open.positive? ? (total_comments.to_f / total_open).round(2) : 0.0

    silent_urgent = open_issues.select do |i|
      %w[high critical].include?(i.priority) && i.comments.empty?
    end

    {
      total_open: total_open,
      total_comments: total_comments,
      avg_comments: avg_comments,
      silent_urgent: silent_urgent
    }
  end
end
