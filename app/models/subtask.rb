class Subtask < ApplicationRecord
  belongs_to :issue

  validates :title, presence: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 1 }

  default_scope { order(:position, :id) }

  def toggle!
    update!(completed: !completed)
  end
end
