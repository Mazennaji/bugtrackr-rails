class HstsHeaderBuilder
  def initialize(max_age: 31_536_000, include_subdomains: true, preload: false)
    @max_age = [ max_age.to_i, 0 ].max
    @include_subdomains = include_subdomains
    @preload = preload
  end

  def call
    parts = [ "max-age=#{@max_age}" ]
    parts << "includeSubDomains" if @include_subdomains
    parts << "preload" if @preload

    {
      max_age: @max_age,
      include_subdomains: @include_subdomains,
      preload: @preload,
      header: "Strict-Transport-Security: #{parts.join('; ')}"
    }
  end
end
