class Activity < ApplicationRecord
  ACTIONS = %w[created updated moved assigned commented labeled unlabeled].freeze

  belongs_to :issue
  belongs_to :user

  validates :action, presence: true, inclusion: { in: ACTIONS }

  scope :recent, -> { order(created_at: :desc) }
end
