class User < ApplicationRecord
  has_secure_password

  has_many :team_members, dependent: :destroy
  has_many :teams, through: :team_members
  has_many :owned_teams, class_name: "Team", foreign_key: "owner_id"
  has_many :comments, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :bookmarks, dependent: :destroy
  has_many :bookmarked_issues, through: :bookmarks, source: :issue

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  before_save :downcase_email

  scope :active, -> { where(banned: false) }
  scope :admins, -> { where(admin: true) }

  private

  def downcase_email
    self.email = email.downcase
  end
end
