class Issue < ApplicationRecord
  belongs_to :column
  belongs_to :assignee, class_name: "User", foreign_key: "assignee_id", optional: true
  has_many :comments, dependent: :destroy
  has_many :notifications, as: :notifiable, dependent: :destroy
  has_many :activities, dependent: :destroy
  has_many :issue_labels, dependent: :destroy
  has_many :labels, through: :issue_labels
  has_many :issue_dependencies, dependent: :destroy
  has_many :blockers, through: :issue_dependencies
  has_many :inverse_dependencies, class_name: "IssueDependency", foreign_key: :blocker_id, dependent: :destroy
  has_many :blocking_issues, through: :inverse_dependencies, source: :issue
  has_many_attached :attachments

  PRIORITIES = %w[low medium high critical].freeze
  MAX_ATTACHMENT_SIZE = 10.megabytes
  ALLOWED_ATTACHMENT_TYPES = %w[
    image/png
    image/jpeg
    image/gif
    image/webp
    application/pdf
    text/plain
    text/csv
    application/json
    application/zip
  ].freeze

  validates :title, presence: true
  validates :priority, inclusion: { in: PRIORITIES }, allow_nil: true
  validate :acceptable_attachments

  default_scope { order(:created_at) }

  def self.ransackable_attributes(auth_object = nil)
    %w[title description priority assignee_id column_id due_date created_at]
  end

  def self.ransackable_associations(auth_object = nil)
    %w[column assignee comments labels]
  end

  def record_activity!(user:, action:, metadata: {})
    activities.create!(user: user, action: action, metadata: metadata)
  end

  private

  def acceptable_attachments
    return unless attachments.attached?

    attachments.each do |attachment|
      if attachment.blob.byte_size > MAX_ATTACHMENT_SIZE
        errors.add(:attachments, "#{attachment.filename} is too large (max 10MB)")
      end

      unless ALLOWED_ATTACHMENT_TYPES.include?(attachment.blob.content_type)
        errors.add(:attachments, "#{attachment.filename} has an unsupported content type")
      end
    end
  end
end
