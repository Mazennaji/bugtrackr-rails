class Worklog < ApplicationRecord
  belongs_to :issue
  belongs_to :user

  validates :minutes, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :logged_at, presence: true

  before_validation :set_default_logged_at, on: :create

  scope :recent, -> { order(logged_at: :desc) }

  private

  def set_default_logged_at
    self.logged_at ||= Time.current
  end
end
