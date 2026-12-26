class GanttTimelineBuilder
  SVG_WIDTH = 760
  LABEL_COL_W = 220
  TIMELINE_W = 516
  ROW_H = 34
  HEADER_H = 34
  PRIORITY_COLORS = {
    "critical" => "#ef4444",
    "high" => "#f97316",
    "medium" => "#3b82f6",
    "low" => "#22c55e"
  }.freeze

  def initialize(project:, horizon_days: 28)
    @project = project
    @horizon_days = horizon_days.to_i.clamp(14, 90)
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @project.issues.includes(:column, :assignee, :sprint).to_a

    window_start = Date.current - 7.days
    window_end = window_start + @horizon_days.days
    total_span_days = [ (window_end - window_start).to_i, 1 ].max

    scheduled_rows = build_issue_bars(issues, done_col_id, window_start, window_end, total_span_days)
    collisions = detect_schedule_collisions(issues, done_col_id)
    ticks = build_date_ticks(window_start, total_span_days)
    today_x = x_for_date(Date.current, window_start, total_span_days)
    svg_height = [ HEADER_H + (scheduled_rows.size * ROW_H) + 18, 120 ].max

    {
      horizon_days: @horizon_days,
      window_start: window_start,
      window_end: window_end,
      svg_width: SVG_WIDTH,
      svg_height: svg_height,
      label_col_w: LABEL_COL_W,
      today_x: today_x,
      ticks: ticks,
      bars: scheduled_rows,
      collisions: collisions
    }
  end

  private

  def build_issue_bars(issues, done_col_id, window_start, window_end, total_span_days)
    candidates = issues.sort_by do |i|
      [ done_col_id && i.column_id == done_col_id ? 1 : 0, i.due_date || (Time.current + 14.days), i.id ]
    end.first(30)

    candidates.each_with_index.map do |issue, idx|
      raw_start = (issue.sprint&.starts_at || issue.created_at).to_date
      raw_end = if issue.due_date
        issue.due_date.to_date
      elsif issue.sprint&.ends_at
        issue.sprint.ends_at.to_date
      else
        raw_start + 4.days
      end
      raw_end = [ raw_end, raw_start + 1.day ].max

      clamped_start = raw_start.clamp(window_start, window_end)
      clamped_end = raw_end.clamp(window_start, window_end)

      x1 = x_for_date(clamped_start, window_start, total_span_days)
      x2 = x_for_date(clamped_end, window_start, total_span_days)
      bar_w = [ (x2 - x1).round(1), 12.0 ].max
      y = HEADER_H + (idx * ROW_H)
      is_done = truthy?(done_col_id && issue.column_id == done_col_id)
      overdue = !is_done && issue.due_date.present? && issue.due_date < Time.current

      {
        issue: issue,
        y: y,
        bar_x: x1,
        bar_y: y + 7,
        bar_w: bar_w,
        bar_h: 18,
        done: is_done,
        overdue: overdue,
        color: is_done ? "#10b981" : PRIORITY_COLORS.fetch(issue.priority.to_s, "#3b82f6"),
        short_label: "##{issue.id} #{issue.title.to_s[0, 22]}",
        span_label: "#{raw_start.strftime('%b %d')} to #{raw_end.strftime('%b %d')}"
      }
    end
  end

  def detect_schedule_collisions(issues, done_col_id)
    dated_open = issues.select do |i|
      !(done_col_id && i.column_id == done_col_id) && i.assignee_id.present? && i.due_date.present?
    end

    by_owner_day = dated_open.group_by { |i| [ i.assignee, i.due_date.to_date ] }
    by_owner_day.filter_map do |(owner, day), group|
      next if group.size < 2

      {
        assignee: owner,
        date: day,
        issues: group
      }
    end.sort_by { |c| c[:date] }
  end

  def build_date_ticks(window_start, total_span_days)
    steps = 5
    (0..steps).map do |idx|
      offset = ((total_span_days.to_f / steps) * idx).round
      day = window_start + offset.days
      {
        x: x_for_date(day, window_start, total_span_days),
        label: day.strftime("%b %d")
      }
    end
  end

  def x_for_date(day, window_start, total_span_days)
    ratio = ((day - window_start).to_f / total_span_days).clamp(0.0, 1.0)
    (LABEL_COL_W + (ratio * TIMELINE_W)).round(1)
  end

  def truthy?(val)
    val ? true : false
  end
end
