class SlaBreachScanner
  def initialize(project:, threshold_days: 7)
    @project = project
    @threshold_days = [ threshold_days.to_i, 1 ].max
  end

  def call
    cutoff = @threshold_days.days.ago
    scope = @project.issues.joins(:column).where(priority: %w[high critical]).where.not("LOWER(columns.name) = ?", "done")
    breaches = scope.where("issues.updated_at < ?", cutoff).includes(:column).order("issues.updated_at ASC").limit(50).map do |issue|
      age_days = ((Time.current - issue.updated_at) / 1.day).round(1)
      { id: issue.id, title: issue.title, priority: issue.priority, status: issue.column&.name || "Unknown", stale_days: age_days }
    end

    { threshold_days: @threshold_days, scanned_count: scope.count, breach_count: breaches.size, breaches: breaches }
  end
end
