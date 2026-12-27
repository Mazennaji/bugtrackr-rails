class DailyFocusPlanner
  PRIORITY_SCORE = {
    "critical" => 40,
    "high" => 26,
    "medium" => 14,
    "low" => 6
  }.freeze

  def initialize(user:)
    @user = user
  end

  def call
    projects = Project.where(team_id: @user.team_ids).includes(:columns).to_a
    done_col_ids = projects.filter_map do |p|
      cols = p.columns.sort_by(&:position)
      cols.size > 1 ? cols.last.id : nil
    end.to_set

    assigned = Issue.joins(:column)
                    .where(columns: { project_id: projects.map(&:id) }, assignee_id: @user.id)
                    .includes(:labels, :subtasks, column: :project)
                    .to_a
    open_items = assigned.reject { |i| done_col_ids.include?(i.column_id) }

    blocking_counts = compute_blocking_counts(open_items.map(&:id), done_col_ids)

    ranked = open_items.map do |issue|
      score, tags = score_issue(issue, blocking_counts[issue.id].to_i)
      est_mins = issue.priority.in?(%w[critical high]) ? 50 : 25
      {
        issue: issue,
        score: score,
        tags: tags,
        est_minutes: est_mins
      }
    end.sort_by { |r| [ -r[:score], r[:issue].due_date || (Time.current + 30.days), r[:issue].id ] }

    morning = ranked.first(3)
    afternoon = ranked.drop(3).first(4)
    backlog_queue = ranked.drop(7)
    today_logged_mins = Worklog.where(user_id: @user.id, logged_at: Time.current.beginning_of_day..Time.current.end_of_day).sum(:minutes)

    {
      total_open: open_items.size,
      overdue_count: open_items.count { |i| i.due_date.present? && i.due_date < Time.current },
      today_logged_hours: (today_logged_mins / 60.0).round(1),
      planned_minutes: (morning + afternoon).sum { |r| r[:est_minutes] },
      morning_block: morning,
      afternoon_block: afternoon,
      backlog_queue: backlog_queue
    }
  end

  private

  def compute_blocking_counts(issue_ids, done_col_ids)
    return {} if issue_ids.empty?

    counts = Hash.new(0)
    IssueDependency.where(blocker_id: issue_ids).includes(:issue).each do |dep|
      counts[dep.blocker_id] += 1 unless done_col_ids.include?(dep.issue.column_id)
    end
    counts
  end

  def score_issue(issue, blocking_n)
    score = PRIORITY_SCORE.fetch(issue.priority.to_s, 10)
    tags = [ issue.priority.to_s.capitalize ]

    if issue.due_date.present?
      if issue.due_date < Time.current
        score += 45
        tags << "Overdue"
      elsif issue.due_date <= Time.current.end_of_day
        score += 32
        tags << "Due Today"
      elsif issue.due_date <= 3.days.from_now
        score += 18
        tags << "Due Soon"
      end
    end

    if blocking_n.positive?
      score += blocking_n * 15
      tags << "Unblocks #{blocking_n}"
    end

    [ score, tags ]
  end
end
