class IssueLabel < ApplicationRecord
  belongs_to :issue
  belongs_to :label

  validates :label_id, uniqueness: { scope: :issue_id, message: "is already applied to this issue" }
  validate :same_project

  private

  def same_project
    return unless issue && label
    return if issue.column.project_id == label.project_id

    errors.add(:label, "must belong to the same project as the issue")
  end
end
