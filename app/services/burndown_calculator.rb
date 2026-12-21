class BurndownCalculator
  CHART_WIDTH = 680
  CHART_HEIGHT = 230
  PAD_X = 44
  PAD_Y = 22
  MAX_SPAN_DAYS = 42

  def initialize(sprint:, done_column_id:)
    @sprint = sprint
    @done_column_id = done_column_id
  end

  def call
    issues = @sprint.issues.to_a
    start_date = (@sprint.starts_at || @sprint.created_at || Time.current).to_date
    raw_end = (@sprint.ends_at ? @sprint.ends_at.to_date : start_date + 13.days)
    end_date = [ [ raw_end, start_date + 1.day ].max, start_date + MAX_SPAN_DAYS.days ].min

    completion_dates = resolve_completion_dates(issues)
    days = (start_date..end_date).to_a
    total_scope = issues.size
    today = Date.current

    series = days.each_with_index.map do |day, idx|
      progress_ratio = days.size > 1 ? idx.to_f / (days.size - 1) : 1.0
      ideal_rem = (total_scope * (1.0 - progress_ratio)).round(2)
      is_future = day > today && @sprint.status != "completed"

      scope_by_day = issues.count { |i| i.created_at.to_date <= day || day == start_date }
      done_by_day = completion_dates.count { |_, done_on| done_on && done_on <= day }
      actual_rem = is_future ? nil : [ total_scope - done_by_day, 0 ].max

      {
        date: day,
        label: day.strftime("%b %d"),
        ideal_remaining: ideal_rem,
        actual_remaining: actual_rem,
        completed_cumulative: done_by_day,
        scope_cumulative: scope_by_day,
        is_future: is_future
      }
    end

    latest_actual = series.reverse.find { |r| !r[:actual_remaining].nil? }
    remaining_now = latest_actual ? latest_actual[:actual_remaining] : total_scope
    ideal_now = latest_actual ? latest_actual[:ideal_remaining] : total_scope
    days_left = [ (end_date - today).to_i, 0 ].max
    required_daily_pace = days_left.positive? ? (remaining_now.to_f / days_left).round(2) : remaining_now.to_f

    {
      sprint: @sprint,
      start_date: start_date,
      end_date: end_date,
      total_scope: total_scope,
      remaining_now: remaining_now,
      completed_now: [ total_scope - remaining_now, 0 ].max,
      days_left: days_left,
      on_track: remaining_now <= (ideal_now + 0.5),
      required_daily_pace: required_daily_pace,
      series: series,
      chart: build_svg(series, total_scope)
    }
  end

  private

  def resolve_completion_dates(issues)
    return {} if issues.empty? || @done_column_id.nil?

    done_issues = issues.select { |i| i.column_id == @done_column_id }
    return {} if done_issues.empty?

    done_ids = done_issues.map(&:id)
    move_timestamps = Activity.where(issue_id: done_ids, action: "moved")
                              .group(:issue_id)
                              .maximum(:created_at)

    done_issues.each_with_object({}) do |issue, acc|
      ts = move_timestamps[issue.id] || issue.updated_at
      acc[issue.id] = ts.to_date
    end
  end

  def build_svg(series, total_scope)
    max_y = [ total_scope, 4 ].max
    usable_w = CHART_WIDTH - (PAD_X * 2)
    usable_h = CHART_HEIGHT - (PAD_Y * 2)
    step_x = series.size > 1 ? usable_w.to_f / (series.size - 1) : usable_w.to_f

    ideal_pts = []
    actual_pts = []
    actual_coords = []

    series.each_with_index do |row, idx|
      x = (PAD_X + (idx * step_x)).round(1)
      y_ideal = (PAD_Y + usable_h - ((row[:ideal_remaining].to_f / max_y) * usable_h)).round(1)
      ideal_pts << "#{x},#{y_ideal}"

      next if row[:actual_remaining].nil?

      y_actual = (PAD_Y + usable_h - ((row[:actual_remaining].to_f / max_y) * usable_h)).round(1)
      actual_pts << "#{x},#{y_actual}"
      actual_coords << [ x, y_actual ]
    end

    baseline_y = (PAD_Y + usable_h).round(1)
    area_pts = if actual_coords.size >= 2
      first_x = actual_coords.first.first
      last_x = actual_coords.last.first
      "#{first_x},#{baseline_y} #{actual_pts.join(' ')} #{last_x},#{baseline_y}"
    else
      ""
    end

    label_indices = [ 0, series.size / 2, series.size - 1 ].uniq
    x_ticks = label_indices.filter_map do |i|
      next unless series[i]

      { x: (PAD_X + (i * step_x)).round(1), label: series[i][:label] }
    end

    {
      width: CHART_WIDTH,
      height: CHART_HEIGHT,
      pad_x: PAD_X,
      pad_y: PAD_Y,
      baseline_y: baseline_y,
      max_y: max_y,
      mid_y: (max_y / 2.0).round(1),
      ideal_points: ideal_pts.join(" "),
      actual_points: actual_pts.join(" "),
      area_points: area_pts,
      x_ticks: x_ticks
    }
  end
end
