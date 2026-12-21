class CumulativeFlowCalculator
  CHART_WIDTH = 680
  CHART_HEIGHT = 240
  PAD_X = 44
  PAD_Y = 22
  PALETTE = %w[#22c55e #3b82f6 #f59e0b #a855f7 #ec4899 #14b8a6].freeze

  def initialize(project:, days_window: 14)
    @project = project
    @days_window = days_window.to_i.clamp(7, 30)
  end

  def call
    columns = @project.columns.order(:position).to_a
    return empty_cfd if columns.empty?

    issues = @project.issues.to_a
    move_events = load_move_history(issues.map(&:id), columns)
    days = ((@days_window - 1).days.ago.to_date..Date.current).to_a

    daily_rows = days.map do |day|
      day_end = day.end_of_day
      counts = columns.each_with_object({}) { |c, h| h[c.id] = 0 }

      issues.each do |issue|
        next if issue.created_at > day_end

        col_id = stage_on_day(issue, day_end, move_events[issue.id], columns.first.id)
        counts[col_id] = counts[col_id].to_i + 1 if counts.key?(col_id)
      end

      {
        date: day,
        label: day.strftime("%b %d"),
        counts: counts,
        total: counts.values.sum
      }
    end

    ordered_cols = columns.reverse
    bands = build_svg_bands(daily_rows, ordered_cols)

    {
      columns: columns,
      days_window: @days_window,
      daily_rows: daily_rows,
      latest_total: daily_rows.last ? daily_rows.last[:total] : 0,
      bands: bands,
      chart: build_chart_meta(daily_rows)
    }
  end

  private

  def load_move_history(issue_ids, columns)
    return {} if issue_ids.empty?

    col_by_name = columns.each_with_object({}) { |c, h| h[c.name.to_s.downcase] = c.id }
    grouped = Hash.new { |h, k| h[k] = [] }

    Activity.where(issue_id: issue_ids, action: "moved").order(:created_at).each do |act|
      meta = act.metadata || {}
      target_name = (meta["to"] || meta["column"] || meta["stage"]).to_s.downcase
      col_id = col_by_name[target_name]
      grouped[act.issue_id] << [ act.created_at, col_id ] if col_id
    end

    grouped
  end

  def stage_on_day(issue, day_end, events, entry_col_id)
    return issue.column_id if day_end >= Time.current.beginning_of_day
    return issue.column_id if events.blank?

    matched = events.select { |ts, _| ts <= day_end }.last
    matched ? matched.last : entry_col_id
  end

  def build_svg_bands(daily_rows, ordered_cols)
    max_total = [ daily_rows.map { |r| r[:total] }.max.to_i, 4 ].max
    usable_w = CHART_WIDTH - (PAD_X * 2)
    usable_h = CHART_HEIGHT - (PAD_Y * 2)
    step_x = daily_rows.size > 1 ? usable_w.to_f / (daily_rows.size - 1) : usable_w.to_f

    baselines = Array.new(daily_rows.size, 0)

    ordered_cols.each_with_index.map do |col, col_idx|
      lower_pts = []
      upper_pts = []

      daily_rows.each_with_index do |row, day_idx|
        x = (PAD_X + (day_idx * step_x)).round(1)
        low_val = baselines[day_idx]
        high_val = low_val + row[:counts][col.id].to_i
        baselines[day_idx] = high_val

        y_low = (PAD_Y + usable_h - ((low_val.to_f / max_total) * usable_h)).round(1)
        y_high = (PAD_Y + usable_h - ((high_val.to_f / max_total) * usable_h)).round(1)

        upper_pts << "#{x},#{y_high}"
        lower_pts << "#{x},#{y_low}"
      end

      polygon = (upper_pts + lower_pts.reverse).join(" ")
      latest_count = daily_rows.last ? daily_rows.last[:counts][col.id].to_i : 0

      {
        column: col,
        color: PALETTE[col_idx % PALETTE.size],
        polygon_points: polygon,
        top_line_points: upper_pts.join(" "),
        latest_count: latest_count
      }
    end
  end

  def build_chart_meta(daily_rows)
    max_total = [ daily_rows.map { |r| r[:total] }.max.to_i, 4 ].max
    usable_w = CHART_WIDTH - (PAD_X * 2)
    usable_h = CHART_HEIGHT - (PAD_Y * 2)
    step_x = daily_rows.size > 1 ? usable_w.to_f / (daily_rows.size - 1) : usable_w.to_f
    idxs = [ 0, daily_rows.size / 2, daily_rows.size - 1 ].uniq

    x_ticks = idxs.filter_map do |i|
      next unless daily_rows[i]

      { x: (PAD_X + (i * step_x)).round(1), label: daily_rows[i][:label] }
    end

    {
      width: CHART_WIDTH,
      height: CHART_HEIGHT,
      pad_x: PAD_X,
      pad_y: PAD_Y,
      baseline_y: (PAD_Y + usable_h).round(1),
      max_y: max_total,
      mid_y: (max_total / 2.0).round(1),
      x_ticks: x_ticks
    }
  end

  def empty_cfd
    { columns: [], days_window: @days_window, daily_rows: [], latest_total: 0, bands: [], chart: {} }
  end
end
