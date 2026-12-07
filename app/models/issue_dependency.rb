class IssueDependency < ApplicationRecord
  belongs_to :issue
  belongs_to :blocker, class_name: "Issue"

  validates :blocker_id, uniqueness: { scope: :issue_id, message: "already blocks this issue" }
  validate :cannot_block_self
  validate :same_project
  validate :no_circular_dependency

  private

  def cannot_block_self
    return unless issue_id.present? && issue_id == blocker_id

    errors.add(:blocker_id, "cannot be the same as the issue")
  end

  def same_project
    return unless issue && blocker
    return if issue.column.project_id == blocker.column.project_id

    errors.add(:blocker, "must belong to the same project")
  end

  def no_circular_dependency
    return unless issue_id.present? && blocker_id.present? && issue_id != blocker_id

    visited = Set.new
    queue = [ blocker_id ]

    while (current_id = queue.shift)
      next if visited.include?(current_id)

      visited.add(current_id)
      upstream_ids = IssueDependency.where(issue_id: current_id).pluck(:blocker_id)

      if upstream_ids.include?(issue_id)
        errors.add(:blocker_id, "would create a circular dependency")
        return
      end

      queue.concat(upstream_ids)
    end
  end
end
