class LabelNamingChecker
  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.order(:name).to_a
    flagged = labels.filter_map do |lbl|
      warnings = []
      warnings << "Too long (>20 chars)" if lbl.name.to_s.length > 20
      warnings << "Contains spaces" if lbl.name.to_s.include?(" ")
      warnings << "Mixed punctuation" if lbl.name.to_s.match?(/[^a-zA-Z0-9_-]/)
      next if warnings.empty?

      { label: lbl, warnings: warnings }
    end

    {
      total_labels: labels.size,
      flagged_count: flagged.size,
      flagged: flagged
    }
  end
end
