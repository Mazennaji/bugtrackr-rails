class DeliveryForecaster
  CHART_WIDTH = 640
  CHART_HEIGHT = 200
  PAD_X = 40
  PAD_Y = 22

  def initialize(project:, override_velocity: nil, extra_scope: 0, weeks_window: 8)
    @project = project
    @override_velocity = override_velocity.present? ? override_velocity.to_f.clamp(0.5, 200.0) : nil
    @extra_scope = extra_scope.to_i.clamp(0, 500)
    @weeks_window = weeks_window.to_i.clamp(4, 16)
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    all_issues = @project.issues.to_a

    done_issues, open_issues = all_issues.partition { |i| done_col_id && i.column_id == done_col_id }
    weekly_samples = build_weekly_samples(all_issues, done_issues)
    completed_series = weekly_samples.map { |w| w[:completed].to_f }
    created_series = weekly_samples.map { |w| w[:created].to_f }

    mean_vel = arithmetic_mean(completed_series)
    std_vel = standard_deviation(completed_series, mean_vel)
    p25_vel = [ percentile(completed_series, 0.25), 0.5 ].max.round(2)
    p50_vel = [ percentile(completed_series, 0.50), mean_vel, 0.5 ].max.round(2)
    p85_vel = [ percentile(completed_series, 0.85), p50_vel, 1.0 ].max.round(2)

    simulated_remaining = open_issues.size + @extra_scope
    effective_vel = @override_velocity || p50_vel

    {
      open_count: open_issues.size,
      done_count: done_issues.size,
      extra_scope: @extra_scope,
      simulated_remaining: simulated_remaining,
      override_velocity: @override_velocity,
      mean_velocity: mean_vel.round(2),
      std_deviation: std_vel.round(2),
      scope_growth_rate: arithmetic_mean(created_series).round(2),
      net_flow_rate: (mean_vel - arithmetic_mean(created_series)).round(2),
      weekly_samples: weekly_samples,
      scenarios: build_scenarios(simulated_remaining, p85_vel, p50_vel, p25_vel, effective_vel),
      chart: build_svg_chart(weekly_samples)
    }
  end

  private

  def build_weekly_samples(all_issues, done_issues)
    now = Time.current.end_of_week
    (@weeks_window - 1).downto(0).map do |offset|
      week_end = now - offset.weeks
      week_start = week_end.beginning_of_week
      created_n = all_issues.count { |i| i.created_at >= week_start && i.created_at <= week_end }
      completed_n = done_issues.count { |i| i.updated_at >= week_start && i.updated_at <= week_end }
      {
        label: week_start.strftime("%b %d"),
        created: created_n,
        completed: completed_n
      }
    end
  end

  def build_scenarios(remaining, p85_vel, p50_vel, p25_vel, custom_vel)
    rows = [
      scenario_row("Optimistic (85th Percentile)", remaining, p85_vel, "Fastest recent weekly pace", "#22c55e"),
      scenario_row("Expected Baseline", remaining, p50_vel, "Median sustainable team throughput", "#3b82f6"),
      scenario_row("Conservative (25th Percentile)", remaining, p25_vel, "Includes buffer for blockers and interruptions", "#f59e0b")
    ]
    if @override_velocity
      rows.unshift(
        scenario_row("Simulated What-If Pace", remaining, custom_vel, "Custom weekly throughput parameter", "#a855f7")
      )
    end
    rows
  end

  def scenario_row(title, remaining, velocity, note, color)
    safe_vel = [ velocity.to_f, 0.25 ].max
    weeks_needed = remaining.zero? ? 0.0 : (remaining.to_f / safe_vel).round(1)
    days_needed = (weeks_needed * 7.0).ceil
    eta_date = Date.current + days_needed.days
    {
      title: title,
      velocity: safe_vel.round(1),
      weeks_needed: weeks_needed,
      eta_date: eta_date,
      note: note,
      color: color
    }
  end

  def build_svg_chart(samples)
    max_val = [ samples.flat_map { |s| [ s[:created], s[:completed] ] }.max.to_i, 4 ].max
    usable_w = CHART_WIDTH - (PAD_X * 2)
    usable_h = CHART_HEIGHT - (PAD_Y * 2)
    step_x = samples.size > 1 ? usable_w.to_f / (samples.size - 1) : usable_w.to_f

    created_pts = []
    completed_pts = []
    dots = []

    samples.each_with_index do |sample, idx|
      x = (PAD_X + (idx * step_x)).round(1)
      y_created = (PAD_Y + usable_h - ((sample[:created].to_f / max_val) * usable_h)).round(1)
      y_completed = (PAD_Y + usable_h - ((sample[:completed].to_f / max_val) * usable_h)).round(1)
      created_pts << "#{x},#{y_created}"
      completed_pts << "#{x},#{y_completed}"
      dots << { x: x, y_created: y_created, y_completed: y_completed, label: sample[:label], created: sample[:created], completed: sample[:completed] }
    end

    {
      width: CHART_WIDTH,
      height: CHART_HEIGHT,
      pad_x: PAD_X,
      pad_y: PAD_Y,
      max_val: max_val,
      mid_val: (max_val / 2.0).round(1),
      created_points: created_pts.join(" "),
      completed_points: completed_pts.join(" "),
      dots: dots
    }
  end

  def arithmetic_mean(values)
    return 0.0 if values.empty?

    values.sum.to_f / values.size
  end

  def standard_deviation(values, mean)
    return 0.0 if values.size < 2

    variance = values.sum { |v| (v - mean)**2 } / values.size.to_f
    Math.sqrt(variance)
  end

  def percentile(values, ratio)
    return 0.0 if values.empty?

    sorted = values.sort
    rank = (ratio * (sorted.size - 1)).clamp(0.0, (sorted.size - 1).to_f)
    lower = sorted[rank.floor]
    upper = sorted[rank.ceil]
    lower + ((upper - lower) * (rank - rank.floor))
  end
end
