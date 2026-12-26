class QuestionRadarScanner
  def initialize(project:, current_user:)
    @project = project
    @current_user = current_user
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil

    open_issues = @project.issues
                          .includes(:column, :assignee, comments: :user)
                          .reject { |i| done_col_id && i.column_id == done_col_id }

    unanswered = open_issues.filter_map do |issue|
      ordered_comments = issue.comments.sort_by(&:created_at)
      pending_q = find_unanswered_question(ordered_comments)
      next unless pending_q

      wait_hours = ((Time.current - pending_q.created_at) / 3600.0).round(1)
      for_me = awaiting_current_user?(issue, pending_q)

      {
        issue: issue,
        comment: pending_q,
        asker: pending_q.user,
        wait_hours: wait_hours,
        awaiting_me: for_me
      }
    end.sort_by { |r| [ r[:awaiting_me] ? 0 : 1, -r[:wait_hours] ] }

    {
      total_count: unanswered.size,
      awaiting_me_count: unanswered.count { |r| r[:awaiting_me] },
      older_than_24h_count: unanswered.count { |r| r[:wait_hours] >= 24.0 },
      items: unanswered
    }
  end

  private

  def find_unanswered_question(ordered_comments)
    return nil if ordered_comments.empty?

    question_idx = ordered_comments.rindex { |c| c.body.to_s.include?("?") }
    return nil unless question_idx

    question = ordered_comments[question_idx]
    later_replies = ordered_comments[(question_idx + 1)..] || []
    answered_by_other = later_replies.any? { |reply| reply.user_id != question.user_id }

    answered_by_other ? nil : question
  end

  def awaiting_current_user?(issue, question)
    return false unless @current_user
    return false if question.user_id == @current_user.id
    return true if issue.assignee_id == @current_user.id

    handle = @current_user.name.to_s.downcase.split.first.to_s
    handle.present? && question.body.to_s.downcase.include?("@#{handle}")
  end
end
