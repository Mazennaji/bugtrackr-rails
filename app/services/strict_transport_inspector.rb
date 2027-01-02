class StrictTransportInspector
  CROSS_DOMAIN_POLICIES = %w[none master-only by-content-type all].freeze

  def initialize(max_age: 31_536_000, include_subdomains: true, cross_domain: "none")
    @max_age = [ max_age.to_i, 0 ].max
    @include_subdomains = include_subdomains
    @cross_domain = CROSS_DOMAIN_POLICIES.include?(cross_domain.to_s) ? cross_domain.to_s : "none"
  end

  def call
    hsts = "max-age=#{@max_age}"
    hsts = "#{hsts}; includeSubDomains" if @include_subdomains

    {
      max_age: @max_age,
      cross_domain: @cross_domain,
      headers: [
        "Strict-Transport-Security: #{hsts}",
        "X-Permitted-Cross-Domain-Policies: #{@cross_domain}",
        "X-Download-Options: noopen"
      ]
    }
  end
end
