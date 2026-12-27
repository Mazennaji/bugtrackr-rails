class DueDateClusterMapper
  def initialize(project:)
    @project = project
  end

  def call
    today = Date.current
    end_of_week = today.end_of_week
    end_of_next_week = (today + 7.days).end_of_week
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil

    dated_issues = @project.issues.where.not(column_id: done_col_id).where.not(due_date: nil).order(:due_date).to_a
    buckets = {
      overdue: [],
      this_week: [],
      next_week: [],
      later: []
    }

    dated_issues.each do |issue|
      if issue.due_date < today
        buckets[:overdue] << issue
      elsif issue.due_date <= end_of_week
        buckets[:this_week] << issue
      elsif issue.due_date <= end_of_next_week
        buckets[:next_week] << issue
      else
        buckets[:later] << issue
      end
    end

    { buckets: buckets, total_dated: dated_issues.size }
  end
end
