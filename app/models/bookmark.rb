class Bookmark < ApplicationRecord
  belongs_to :user
  belongs_to :issue

  validates :issue_id, uniqueness: { scope: :user_id, message: "is already bookmarked" }
end
