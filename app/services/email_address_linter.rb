class EmailAddressLinter
  DISPOSABLE_DOMAINS = %w[mailinator.com tempmail.com 10minutemail.com guerrillamail.com].freeze
  EMAIL_REGEX = /\A[a-zA-Z0-9.!#$%&'*+\/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+\z/

  def initialize(email:)
    @raw = email.to_s.strip
  end

  def call
    normalized = @raw.downcase
    valid = normalized.match?(EMAIL_REGEX)
    local, domain = normalized.split("@", 2)
    {
      valid: valid,
      normalized: normalized,
      local_part: local.to_s,
      domain: domain.to_s,
      disposable: DISPOSABLE_DOMAINS.include?(domain)
    }
  end
end
