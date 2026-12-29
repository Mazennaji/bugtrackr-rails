class HttpStatusReference
  CODES = [
    { code: 200, name: "OK", category: "2xx Success", usage: "Standard successful GET, PATCH, or PUT response" },
    { code: 201, name: "Created", category: "2xx Success", usage: "Resource successfully created via POST" },
    { code: 204, name: "No Content", category: "2xx Success", usage: "Successful DELETE with empty response body" },
    { code: 400, name: "Bad Request", category: "4xx Client Error", usage: "Malformed JSON or invalid request syntax" },
    { code: 401, name: "Unauthorized", category: "4xx Client Error", usage: "Missing or invalid Bearer JWT token" },
    { code: 403, name: "Forbidden", category: "4xx Client Error", usage: "Authenticated user lacks team role permission" },
    { code: 404, name: "Not Found", category: "4xx Client Error", usage: "Requested resource ID does not exist" },
    { code: 422, name: "Unprocessable Content", category: "4xx Client Error", usage: "Validation failed on submitted fields" },
    { code: 429, name: "Too Many Requests", category: "4xx Client Error", usage: "Rate limit exceeded" },
    { code: 500, name: "Internal Server Error", category: "5xx Server Error", usage: "Unexpected server-side exception" },
    { code: 503, name: "Service Unavailable", category: "5xx Server Error", usage: "Temporary maintenance or dependency outage" }
  ].freeze

  def initialize(query: nil)
    @query = query.to_s.strip.downcase
  end

  def call
    filtered = if @query.empty?
                 CODES
    else
                 CODES.select { |c| c[:code].to_s.include?(@query) || c[:name].downcase.include?(@query) || c[:category].downcase.include?(@query) }
    end

    { query: @query, count: filtered.size, codes: filtered }
  end
end
