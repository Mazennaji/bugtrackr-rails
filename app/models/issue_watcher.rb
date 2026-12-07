class IssueWatcher < ApplicationRecord
  belongs_to :issue
  belongs_to :user

  validates :user_id, uniqueness: { scope: :issue_id, message: "is already watching this issue" }
end
