class User < ApplicationRecord
  AVATAR_TYPES = %w[image/png image/jpeg image/webp image/gif].freeze
  MAX_AVATAR_SIZE = 5.megabytes

  has_secure_password
  generates_token_for :password_reset, expires_in: 15.minutes
  has_one_attached :avatar

  has_many :team_members, dependent: :destroy
  has_many :teams, through: :team_members
  has_many :owned_teams, class_name: "Team", foreign_key: "owner_id"
  has_many :comments, dependent: :destroy
  has_many :worklogs, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :bookmarks, dependent: :destroy
  has_many :bookmarked_issues, through: :bookmarks, source: :issue

  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }
  validate :acceptable_avatar

  before_save :downcase_email

  scope :active, -> { where(banned: false) }
  scope :admins, -> { where(admin: true) }

  private

  def downcase_email
    self.email = email.downcase
  end

  def acceptable_avatar
    return unless avatar.attached?

    errors.add(:avatar, "must be a PNG, JPEG, WebP, or GIF image") unless AVATAR_TYPES.include?(avatar.blob.content_type)
    errors.add(:avatar, "must be smaller than 5MB") if avatar.blob.byte_size > MAX_AVATAR_SIZE
  end
end
