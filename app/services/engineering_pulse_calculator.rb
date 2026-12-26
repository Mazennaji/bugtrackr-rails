class EngineeringPulseCalculator
  DEFECT_KEYWORDS = %w[bug defect regression crash fix broken hotfix incident error].freeze

  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(7, 90)
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    since = @days_window.days.ago

    all_issues = @project.issues.includes(:labels).to_a
    shipped_in_window = all_issues.select do |i|
      done_col_id && i.column_id == done_col_id && i.updated_at >= since
    end

    weeks_factor = (@days_window / 7.0)
    weekly_freq = (shipped_in_window.size.to_f / weeks_factor).round(2)
    lead_hours_list = shipped_in_window.map { |i| [ (i.updated_at - i.created_at) / 3600.0, 0.1 ].max }
    median_lead_hours = median(lead_hours_list).round(1)

    defect_shipped = shipped_in_window.select { |i| defect_issue?(i) }
    defect_ratio_pct = shipped_in_window.any? ? ((defect_shipped.size.to_f / shipped_in_window.size) * 100).round(1) : 0.0

    critical_shipped = shipped_in_window.select { |i| i.priority == "critical" }
    critical_hours = critical_shipped.map { |i| [ (i.updated_at - i.created_at) / 3600.0, 0.1 ].max }
    mttr_hours = median(critical_hours).round(1)

    {
      days_window: @days_window,
      shipped_count: shipped_in_window.size,
      weekly_frequency: weekly_freq,
      frequency_tier: classify_frequency(weekly_freq),
      median_lead_hours: median_lead_hours,
      lead_tier: classify_lead_time(median_lead_hours),
      defect_ratio_pct: defect_ratio_pct,
      defect_tier: classify_defect_ratio(defect_ratio_pct),
      mttr_hours: mttr_hours,
      mttr_tier: classify_mttr(mttr_hours, critical_shipped.size),
      weekly_bars: build_weekly_bars(all_issues, done_col_id)
    }
  end

  private

  def defect_issue?(issue)
    return true if issue.priority == "critical"
    return true if issue.labels.any? { |l| l.name.downcase.include?("bug") || l.name.downcase.include?("security") }

    tokens = "#{issue.title} #{issue.description}".downcase.scan(/[a-z0-9]+/)
    (tokens & DEFECT_KEYWORDS).any?
  end

  def classify_frequency(per_week)
    if per_week >= 7.0 then { label: "Elite", color: "#22c55e" }
    elsif per_week >= 3.0 then { label: "High", color: "#3b82f6" }
    elsif per_week >= 1.0 then { label: "Moderate", color: "#f59e0b" }
    else { label: "Warming Up", color: "#64748b" }
    end
  end

  def classify_lead_time(hours)
    return { label: "No Samples", color: "#64748b" } if hours.zero?

    if hours <= 24.0 then { label: "Elite (<1d)", color: "#22c55e" }
    elsif hours <= 72.0 then { label: "High (<3d)", color: "#3b82f6" }
    elsif hours <= 168.0 then { label: "Moderate (<7d)", color: "#f59e0b" }
    else { label: "Extended", color: "#ef4444" }
    end
  end

  def classify_defect_ratio(pct)
    if pct <= 15.0 then { label: "Elite (<=15%)", color: "#22c55e" }
    elsif pct <= 30.0 then { label: "Stable (<=30%)", color: "#3b82f6" }
    else { label: "High Rework", color: "#f59e0b" }
    end
  end

  def classify_mttr(hours, count)
    return { label: "Zero Incidents", color: "#22c55e" } if count.zero?

    if hours <= 12.0 then { label: "Rapid (<12h)", color: "#22c55e" }
    elsif hours <= 48.0 then { label: "Standard (<48h)", color: "#3b82f6" }
    else { label: "Needs Triage", color: "#ef4444" }
    end
  end

  def build_weekly_bars(all_issues, done_col_id)
    now = Time.current.end_of_week
    counts = 5.downto(0).map do |offset|
      w_end = now - offset.weeks
      w_start = w_end.beginning_of_week
      done_n = all_issues.count do |i|
        done_col_id && i.column_id == done_col_id && i.updated_at >= w_start && i.updated_at <= w_end
      end
      { label: w_start.strftime("%b %d"), count: done_n }
    end

    max_n = [ counts.map { |c| c[:count] }.max.to_i, 1 ].max
    counts.each_with_index.map do |row, idx|
      h = ((row[:count].to_f / max_n) * 115).round(1)
      {
        label: row[:label],
        count: row[:count],
        x: 38 + (idx * 94),
        y: (145 - h).round(1),
        bar_height: [ h, 2.0 ].max
      }
    end
  end

  def median(values)
    return 0.0 if values.empty?

    sorted = values.sort
    mid = sorted.size / 2
    sorted.size.odd? ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2.0
  end
end
