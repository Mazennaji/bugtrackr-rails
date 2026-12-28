class WebhookPayloadSimulator
  def initialize(webhook:, event: "issue.created")
    @webhook = webhook
    @event = event
  end

  def call
    payload = {
      event: @event,
      timestamp: Time.current.iso8601,
      project_id: @webhook.project_id,
      sample: { issue_id: 1, title: "Sample simulated issue", priority: "high" }
    }.to_json
    sig = WebhookSignatureTester.new(secret: @webhook.secret, payload: payload).call
    { url: @webhook.url, header_name: sig[:header_name], signature: sig[:signature], payload: payload }
  end
end
