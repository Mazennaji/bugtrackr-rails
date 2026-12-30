class CacheControlBuilder
  def initialize(visibility: "public", max_age: 300, swr: 60)
    @visibility = visibility == "private" ? "private" : "public"
    @max_age = [ max_age.to_i, 0 ].max
    @swr = [ swr.to_i, 0 ].max
  end

  def call
    directives = [ @visibility, "max-age=#{@max_age}" ]
    directives << "stale-while-revalidate=#{@swr}" if @swr.positive?
    {
      visibility: @visibility,
      max_age: @max_age,
      swr: @swr,
      header: "Cache-Control: #{directives.join(', ')}"
    }
  end
end
