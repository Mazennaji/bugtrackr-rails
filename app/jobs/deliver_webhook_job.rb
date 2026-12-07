require "net/http"

class DeliverWebhookJob < ApplicationJob
  queue_as :default

  def perform(webhook_id, event_name, payload)
    webhook = Webhook.active.find_by(id: webhook_id)
    return unless webhook

    uri = URI.parse(webhook.url)
    body = { event: event_name, timestamp: Time.current.iso8601, data: payload }.to_json

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = 5
    http.read_timeout = 10

    request = Net::HTTP::Post.new(uri.request_uri)
    request["Content-Type"] = "application/json"
    request["X-BugTrackr-Event"] = event_name
    request["X-BugTrackr-Signature"] = webhook.sign(body)
    request.body = body

    http.request(request)
  rescue StandardError => e
    Rails.logger.error("Webhook delivery failed for ##{webhook_id}: #{e.class} - #{e.message}")
  end
end
