class LabelTaxonomyAuditor
  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.includes(:issues).order(:name).to_a
    label_stats = labels.map do |label|
      {
        label: label,
        issue_count: label.issues.size
      }
    end.sort_by { |s| -s[:issue_count] }

    unused_labels = label_stats.select { |s| s[:issue_count].zero? }.map { |s| s[:label] }

    normalized_groups = labels.group_by { |l| l.name.to_s.downcase.gsub(/[^a-z0-9]/, "") }
    duplicate_groups = normalized_groups.values.select { |group| group.size > 1 }

    unlabeled_high = @project.issues
                             .includes(:column, :labels)
                             .where(priority: %w[critical high])
                             .select { |i| i.labels.empty? }

    {
      total_labels: labels.size,
      unused_count: unused_labels.size,
      duplicate_groups_count: duplicate_groups.size,
      unlabeled_high_count: unlabeled_high.size,
      label_stats: label_stats,
      unused_labels: unused_labels,
      duplicate_groups: duplicate_groups,
      unlabeled_high: unlabeled_high
    }
  end
end
