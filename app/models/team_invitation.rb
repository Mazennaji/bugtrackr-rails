require "securerandom"

class TeamInvitation < ApplicationRecord
  belongs_to :team
  belongs_to :invited_by, class_name: "User"

  validates :email, presence: true
  validates :role, inclusion: { in: TeamMember::ROLES }
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true

  before_validation :prepare_invitation, on: :create

  scope :pending, -> { where(accepted_at: nil).where("expires_at > ?", Time.current) }

  def expired?
    expires_at <= Time.current
  end

  def accept!(user)
    raise ExceptionHandler::ForbiddenError, "Invitation has expired" if expired?
    raise ExceptionHandler::ForbiddenError, "Invitation already accepted" if accepted_at.present?
    raise ExceptionHandler::ForbiddenError, "Invitation email does not match your account" unless user.email.downcase == email.downcase

    ActiveRecord::Base.transaction do
      TeamMember.find_or_create_by!(team: team, user: user) { |m| m.role = role }
      update!(accepted_at: Time.current)
    end
  end

  private

  def prepare_invitation
    self.email = email.to_s.downcase.strip
    self.token ||= SecureRandom.hex(20)
    self.expires_at ||= 7.days.from_now
  end
end
