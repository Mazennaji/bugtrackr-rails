class CorsHeaderBuilder
  METHODS = %w[GET POST PATCH PUT DELETE OPTIONS].freeze

  def initialize(origin: "https://app.bugtrackr.dev", methods: %w[GET POST], credentials: false)
    @origin = origin.to_s.strip.presence || "*"
    @methods = Array(methods).map(&:to_s).select { |m| METHODS.include?(m) }
    @methods = %w[GET POST] if @methods.empty?
    @credentials = credentials
  end

  def call
    headers = [
      "Access-Control-Allow-Origin: #{@origin}",
      "Access-Control-Allow-Methods: #{@methods.join(', ')}",
      "Access-Control-Allow-Headers: Content-Type, Authorization"
    ]
    headers << "Access-Control-Allow-Credentials: true" if @credentials && @origin != "*"

    {
      origin: @origin,
      methods: @methods,
      headers: headers
    }
  end
end
