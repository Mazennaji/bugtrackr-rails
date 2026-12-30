class CurlCommandBuilder
  METHODS = %w[GET POST PATCH PUT DELETE].freeze

  def initialize(method: "GET", url:, token: nil, body: nil)
    @method = METHODS.include?(method.to_s.upcase) ? method.to_s.upcase : "GET"
    @url = url.to_s.strip
    @token = token.to_s.strip
    @body = body.to_s.strip
  end

  def call
    parts = [ "curl -X #{@method} '#{@url}'" ]
    parts << "-H 'Authorization: Bearer #{@token}'" unless @token.empty?
    if !@body.empty? && %w[POST PATCH PUT].include?(@method)
      parts << "-H 'Content-Type: application/json'"
      parts << "-d '#{@body}'"
    end

    { method: @method, command: parts.join(" ") }
  end
end
