class ReferrerPolicyBuilder
  POLICIES = %w[
    strict-origin-when-cross-origin
    no-referrer
    same-origin
    strict-origin
  ].freeze

  def initialize(policy: "strict-origin-when-cross-origin", camera: false, microphone: false)
    @policy = POLICIES.include?(policy.to_s) ? policy.to_s : POLICIES.first
    @camera = camera
    @microphone = microphone
  end

  def call
    perms = [
      "camera=#{@camera ? '(self)' : '()'}",
      "microphone=#{@microphone ? '(self)' : '()'}",
      "geolocation=()"
    ].join(", ")

    {
      policy: @policy,
      referrer_header: "Referrer-Policy: #{@policy}",
      permissions_header: "Permissions-Policy: #{perms}"
    }
  end
end
