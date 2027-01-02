class HttpCacheDirectiveBuilder
  MODES = %w[public private no-store no-cache].freeze

  def initialize(mode: "public", max_age: 300, swr: 60)
    @mode = MODES.include?(mode.to_s) ? mode.to_s : "public"
    @max_age = [ max_age.to_i, 0 ].max
    @swr = [ swr.to_i, 0 ].max
  end

  def call
    parts = [ @mode ]
    unless @mode == "no-store"
      parts << "max-age=#{@max_age}"
      parts << "stale-while-revalidate=#{@swr}" if @swr.positive?
    end

    {
      mode: @mode,
      max_age: @max_age,
      swr: @swr,
      header: "Cache-Control: #{parts.join(', ')}"
    }
  end
end
