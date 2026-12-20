class Team < ApplicationRecord
  belongs_to :owner, class_name: "User"
  has_many :team_members, dependent: :destroy
  has_many :members, through: :team_members, source: :user
  has_many :users, through: :team_members
  has_many :projects, dependent: :destroy
  has_many :team_invitations, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true

  before_validation :generate_slug, on: :create

  private

  def generate_slug
    return if name.blank? || slug.present?

    base = name.downcase.gsub(/\s+/, "-").gsub(/[^a-z0-9-]/, "").presence || "team"
    candidate = base
    counter = 2
    while Team.exists?(slug: candidate)
      candidate = "#{base}-#{counter}"
      counter += 1
    end
    self.slug = candidate
  end
end
