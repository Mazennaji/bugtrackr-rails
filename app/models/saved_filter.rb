class SavedFilter < ApplicationRecord
  belongs_to :project
  belongs_to :user

  validates :name, presence: true

  scope :visible_to, ->(user) { where(shared: true).or(where(user_id: user.id)) }
end
