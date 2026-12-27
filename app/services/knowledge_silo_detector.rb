class KnowledgeSiloDetector
  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.includes(issues: :assignee).order(:name).to_a

    silos = labels.filter_map do |label|
      assigned = label.issues.select { |i| i.assignee.present? }
      next if assigned.size < 3

      grouped = assigned.group_by(&:assignee).transform_values(&:size)
      top_user, top_count = grouped.max_by { |_, count| count }
      share_pct = ((top_count.to_f / assigned.size) * 100).round(1)
      next if share_pct < 75.0

      {
        label: label,
        top_user: top_user,
        top_count: top_count,
        total_assigned: assigned.size,
        share_pct: share_pct
      }
    end.sort_by { |s| -s[:share_pct] }

    {
      silo_count: silos.size,
      silos: silos
    }
  end
end
