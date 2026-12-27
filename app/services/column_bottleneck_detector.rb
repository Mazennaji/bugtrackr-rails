class ColumnBottleneckDetector
  def initialize(project:, wip_threshold: 8)
    @project = project
    @wip_threshold = wip_threshold.to_i.clamp(2, 50)
  end

  def call
    columns = @project.columns.includes(:issues).order(:position).to_a
    rows = columns.map do |col|
      count = col.issues.size
      avg_age_days = if count.zero?
                       0.0
      else
                       (col.issues.sum { |i| (Time.current - i.created_at) / 1.day } / count).round(1)
      end
      {
        column: col,
        issue_count: count,
        avg_age_days: avg_age_days,
        over_wip: count > @wip_threshold
      }
    end

    {
      wip_threshold: @wip_threshold,
      bottleneck_count: rows.count { |r| r[:over_wip] },
      rows: rows
    }
  end
end
