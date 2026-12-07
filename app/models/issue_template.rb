class IssueTemplate < ApplicationRecord
  belongs_to :project

  validates :name, presence: true, uniqueness: { scope: :project_id, case_sensitive: false }
  validates :default_priority, inclusion: { in: Issue::PRIORITIES }, allow_nil: true
end
