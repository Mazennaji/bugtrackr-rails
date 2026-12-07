require "openssl"
require "securerandom"

class Webhook < ApplicationRecord
  SUPPORTED_EVENTS = %w[
    issue.created
    issue.updated
    issue.moved
    issue.deleted
    comment.created
  ].freeze

  belongs_to :project

  validates :url, presence: true, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: "must be a valid HTTP(S) URL" }
  validates :secret, presence: true
  validate :valid_events

  before_validation :generate_secret, on: :create

  scope :active, -> { where(active: true) }

  def sign(payload_json)
    "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', secret, payload_json)}"
  end

  private

  def generate_secret
    self.secret = SecureRandom.hex(24) if secret.blank?
  end

  def valid_events
    invalid = Array(events) - SUPPORTED_EVENTS
    return if invalid.empty?

    errors.add(:events, "contains unsupported events: #{invalid.join(', ')}")
  end
end
