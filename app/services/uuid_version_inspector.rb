class UuidVersionInspector
  UUID_REGEX = /\A([0-9a-f]{8})-([0-9a-f]{4})-([0-9a-f])([0-9a-f]{3})-([0-9a-f])([0-9a-f]{3})-([0-9a-f]{12})\z/i

  def initialize(uuid:)
    @raw = uuid.to_s.strip
  end

  def call
    match = @raw.match(UUID_REGEX)
    return { valid: false, error: "Not a valid UUID (8-4-4-4-12 hex)" } unless match

    version = match[3].to_i(16)
    variant_nibble = match[5].to_i(16)
    variant = variant_nibble >= 8 && variant_nibble <= 11 ? "RFC 4122" : "Other"

    {
      valid: true,
      canonical: @raw.downcase,
      version: "v#{version}",
      variant: variant
    }
  end
end
