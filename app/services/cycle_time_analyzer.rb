class CycleTimeAnalyzer
  BUCKETS = [
    { key: "under_24h", label: "< 24h", max_hours: 24.0, color: "#22c55e" },
    { key: "1_to_3d", label: "1-3 days", max_hours: 72.0, color: "#3b82f6" },
    { key: "3_to_7d", label: "3-7 days", max_hours: 168.0, color: "#f59e0b" },
    { key: "7_to_14d", label: "7-14 days", max_hours: 336.0, color: "#f97316" },
    { key: "over_14d", label: "14+ days", max_hours: Float::INFINITY, color: "#ef4444" }
  ].freeze

  def initialize(project:)
    @project = project
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    done_issues = done_col_id ? @project.issues.where(column_id: done_col_id).includes(:assignee).to_a : []

    move_map = load_move_bounds(done_issues.map(&:id))

    samples = done_issues.map do |issue|
      first_move, last_move = move_map[issue.id] || [ nil, nil ]
      completed_at = last_move || issue.updated_at
      started_at = first_move || issue.created_at

      lead_hours = [ ((completed_at - issue.created_at) / 3600.0).round(2), 0.1 ].max
      cycle_hours = [ ((completed_at - started_at) / 3600.0).round(2), 0.1 ].max

      {
        issue: issue,
        lead_hours: lead_hours,
        cycle_hours: cycle_hours,
        completed_at: completed_at
      }
    end.sort_by { |s| -s[:completed_at].to_i }

    lead_series = samples.map { |s| s[:lead_hours] }
    cycle_series = samples.map { |s| s[:cycle_hours] }

    {
      sample_count: samples.size,
      p50_lead_hours: percentile(lead_series, 0.50),
      p75_lead_hours: percentile(lead_series, 0.75),
      p85_lead_hours: percentile(lead_series, 0.85),
      p95_lead_hours: percentile(lead_series, 0.95),
      p50_cycle_hours: percentile(cycle_series, 0.50),
      p85_cycle_hours: percentile(cycle_series, 0.85),
      by_priority: breakdown_by_priority(samples),
      histogram: build_histogram(lead_series),
      recent_samples: samples.first(20)
    }
  end

  private

  def load_move_bounds(issue_ids)
    return {} if issue_ids.empty?

    bounds = {}
    Activity.where(issue_id: issue_ids, action: "moved").order(:created_at).each do |act|
      pair = bounds[act.issue_id]
      if pair.nil?
        bounds[act.issue_id] = [ act.created_at, act.created_at ]
      else
        pair[1] = act.created_at
      end
    end
    bounds
  end

  def breakdown_by_priority(samples)
    Issue::PRIORITIES.reverse.map do |prio|
      matching = samples.select { |s| s[:issue].priority == prio }.map { |s| s[:lead_hours] }
      {
        priority: prio,
        count: matching.size,
        p50_hours: percentile(matching, 0.50),
        p85_hours: percentile(matching, 0.85)
      }
    end
  end

  def build_histogram(lead_series)
    counts = BUCKETS.each_with_object({}) { |b, h| h[b[:key]] = 0 }
    lead_series.each do |hrs|
      bucket = BUCKETS.find { |b| hrs <= b[:max_hours] } || BUCKETS.last
      counts[bucket[:key]] += 1
    end

    max_count = [ counts.values.max.to_i, 1 ].max
    BUCKETS.each_with_index.map do |b, idx|
      cnt = counts[b[:key]]
      bar_h = ((cnt.to_f / max_count) * 120).round(1)
      {
        label: b[:label],
        color: b[:color],
        count: cnt,
        x: 42 + (idx * 116),
        y: (150 - bar_h).round(1),
        bar_height: [ bar_h, 2.0 ].max
      }
    end
  end

  def percentile(values, ratio)
    return 0.0 if values.empty?

    sorted = values.sort
    rank = (ratio * (sorted.size - 1)).clamp(0.0, (sorted.size - 1).to_f)
    lower = sorted[rank.floor]
    upper = sorted[rank.ceil]
    (lower + ((upper - lower) * (rank - rank.floor))).round(1)
  end
end
