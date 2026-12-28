class ResponseHeadersInspector
  def call
    headers = Rails.application.config.action_dispatch.default_headers || {}
    {
      default_headers: headers,
      force_ssl: Rails.application.config.force_ssl,
      filter_parameters: Rails.application.config.filter_parameters.map(&:to_s)
    }
  end
end
