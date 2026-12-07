class Label < ApplicationRecord
  HEX_COLOR_REGEX = /\A#[0-9a-fA-F]{6}\z/

  belongs_to :project
  has_many :issue_labels, dependent: :destroy
  has_many :issues, through: :issue_labels

  validates :name, presence: true, uniqueness: { scope: :project_id, case_sensitive: false }
  validates :color, presence: true, format: { with: HEX_COLOR_REGEX, message: "must be a valid hex color (e.g. #ef4444)" }

  def self.ransackable_attributes(auth_object = nil)
    %w[id name color]
  end
end
