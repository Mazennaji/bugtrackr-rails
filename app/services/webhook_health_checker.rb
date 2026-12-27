class WebhookHealthChecker
  def initialize(project:)
    @project = project
  end

  def call
    hooks = @project.webhooks.order(:created_at).to_a
    checks = hooks.map do |hook|
      issues = []
      issues << "Inactive" unless hook.active?
      issues << "Non-HTTPS URL" unless hook.url.to_s.start_with?("https://")
      issues << "Missing secret" if hook.secret.to_s.strip.blank?
      {
        webhook: hook,
        healthy: issues.empty?,
        warnings: issues
      }
    end

    {
      total_hooks: hooks.size,
      healthy_count: checks.count { |c| c[:healthy] },
      checks: checks
    }
  end
end
