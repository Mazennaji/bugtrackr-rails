class OrphanedSubtaskScanner
  def initialize(project:)
    @project = project
  end

  def call
    done_col = @project.columns.order(:position).last
    return { items: [], total_unchecked: 0 } unless done_col

    done_issues = done_col.issues.includes(:subtasks).to_a
    items = done_issues.filter_map do |issue|
      unchecked = issue.subtasks.reject(&:completed)
      next if unchecked.empty?

      { issue: issue, unchecked_count: unchecked.size, total_subtasks: issue.subtasks.size }
    end

    { items: items, total_unchecked: items.sum { |i| i[:unchecked_count] } }
  end

  def resolve_all!(actor: nil)
    done_col = @project.columns.order(:position).last
    return 0 unless done_col

    count = 0
    done_col.issues.includes(:subtasks).each do |issue|
      issue.subtasks.where(completed: false).find_each do |sub|
        sub.update!(completed: true)
        count += 1
      end
      if actor && count.positive?
        Activity.create!(issue: issue, user: actor, action: "updated", metadata: { source: "orphan_subtasks" })
      end
    end
    count
  end
end
