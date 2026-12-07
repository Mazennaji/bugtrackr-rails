require "net/http"

class DeliverWebhookJob < ApplicationJob
  queue_as :default

  def perform(webhook_id, event_name, payload)
    webhook = Webhook.active.find_by(id: webhook_id)
    return unless webhook

    uri = URI.parse(webhook.url)
    return unless uri.is_a?(URI::HTTP) && uri.host.present?

    body = { event: event_name, timestamp: Time.current.iso8601, data: payload }.to_json
    request = Net::HTTP::Post.new(uri.request_uri)
    request["Content-Type"] = "application/json"
    request["X-BugTrackr-Event"] = event_name
    request["X-BugTrackr-Signature"] = webhook.sign(body)
    request.body = body

    Net::HTTP.start(
      uri.hostname,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: 5,
      read_timeout: 10
    ) { |http| http.request(request) }
  rescue StandardError => e
    Rails.logger.error("Webhook delivery failed for ##{webhook_id}: #{e.class} - #{e.message}")
  end
end
