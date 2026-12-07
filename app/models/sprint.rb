class Sprint < ApplicationRecord
  STATUSES = %w[planned active completed].freeze

  belongs_to :project
  has_many :issues, dependent: :nullify

  validates :name, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validate :end_date_after_start_date

  scope :active, -> { where(status: "active") }

  def start!
    update!(status: "active", starts_at: starts_at || Time.current)
  end

  def complete!
    update!(status: "completed", ends_at: ends_at || Time.current)
  end

  def progress
    total = issues.count
    completed = issues.joins(:column).where(columns: { name: "Done" }).count
    { total_issues: total, completed_issues: completed }
  end

  private

  def end_date_after_start_date
    return if starts_at.blank? || ends_at.blank?
    return if ends_at > starts_at

    errors.add(:ends_at, "must be after starts_at")
  end
end
