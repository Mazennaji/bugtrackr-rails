class TimeBudgetAnalyzer
  BASE_BUDGET_HOURS = {
    "critical" => 8.0,
    "high" => 5.0,
    "medium" => 3.0,
    "low" => 1.5
  }.freeze

  def initialize(project:, multiplier: 1.0)
    @project = project
    @multiplier = multiplier.present? ? multiplier.to_f.clamp(0.25, 5.0) : 1.0
  end

  def call
    issues = @project.issues.includes(:column, :assignee, :sprint, :labels, :worklogs).to_a

    issue_rows = issues.map do |issue|
      budget_h = (BASE_BUDGET_HOURS.fetch(issue.priority.to_s, 3.0) * @multiplier).round(2)
      actual_h = (issue.worklogs.sum(&:minutes) / 60.0).round(2)
      variance_h = (actual_h - budget_h).round(2)
      burn_pct = budget_h.positive? ? ((actual_h / budget_h) * 100).round : 0
      status = if actual_h > budget_h
        "over_budget"
      elsif actual_h.zero?
        "unlogged"
      else
        "within_budget"
      end

      {
        issue: issue,
        budget_hours: budget_h,
        actual_hours: actual_h,
        variance_hours: variance_h,
        burn_pct: burn_pct,
        status: status
      }
    end.sort_by { |r| [ -r[:variance_hours], -r[:actual_hours], r[:issue].id ] }

    total_budget = issue_rows.sum { |r| r[:budget_hours] }.round(1)
    total_actual = issue_rows.sum { |r| r[:actual_hours] }.round(1)
    total_variance = (total_actual - total_budget).round(1)
    overall_burn_pct = total_budget.positive? ? ((total_actual / total_budget) * 100).round : 0

    {
      multiplier: @multiplier,
      total_budget_hours: total_budget,
      total_actual_hours: total_actual,
      total_variance_hours: total_variance,
      overall_burn_pct: overall_burn_pct,
      over_budget_count: issue_rows.count { |r| r[:status] == "over_budget" },
      issue_rows: issue_rows,
      sprint_rows: summarize_by_sprint(issue_rows),
      label_rows: summarize_by_label(issue_rows)
    }
  end

  private

  def summarize_by_sprint(issue_rows)
    @project.sprints.order(created_at: :desc).map do |sprint|
      matching = issue_rows.select { |r| r[:issue].sprint_id == sprint.id }
      b_sum = matching.sum { |r| r[:budget_hours] }.round(1)
      a_sum = matching.sum { |r| r[:actual_hours] }.round(1)
      {
        sprint: sprint,
        issue_count: matching.size,
        budget_hours: b_sum,
        actual_hours: a_sum,
        variance_hours: (a_sum - b_sum).round(1),
        burn_pct: b_sum.positive? ? ((a_sum / b_sum) * 100).round : 0
      }
    end
  end

  def summarize_by_label(issue_rows)
    @project.labels.order(:name).map do |label|
      matching = issue_rows.select { |r| r[:issue].labels.any? { |l| l.id == label.id } }
      b_sum = matching.sum { |r| r[:budget_hours] }.round(1)
      a_sum = matching.sum { |r| r[:actual_hours] }.round(1)
      {
        label: label,
        issue_count: matching.size,
        budget_hours: b_sum,
        actual_hours: a_sum,
        variance_hours: (a_sum - b_sum).round(1)
      }
    end
  end
end
