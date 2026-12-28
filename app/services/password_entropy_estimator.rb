class PasswordEntropyEstimator
  def initialize(candidate:)
    @candidate = candidate.to_s
  end

  def call
    pool = 0
    pool += 26 if @candidate.match?(/[a-z]/)
    pool += 26 if @candidate.match?(/[A-Z]/)
    pool += 10 if @candidate.match?(/[0-9]/)
    pool += 32 if @candidate.match?(/[^a-zA-Z0-9]/)

    entropy = pool.positive? && !@candidate.empty? ? (@candidate.length * Math.log2(pool)).round(1) : 0.0
    tier = if entropy >= 80
             "Strong"
    elsif entropy >= 50
             "Moderate"
    else
             "Weak"
    end

    {
      length: @candidate.length,
      charset_pool: pool,
      entropy_bits: entropy,
      tier: tier
    }
  end
end
