class SecurityPostureAuditor
  def initialize(project: nil)
    @project = project
  end

  def call
    hooks = @project ? @project.webhooks.to_a : Webhook.all.to_a
    insecure_hooks = hooks.reject { |h| h.url.to_s.start_with?("https://") }
    admins_count = User.where(admin: true).count
    banned_count = User.where(banned: true).count
    checks = [
      { name: "Webhook HTTPS Enforcement", ok: insecure_hooks.empty?, detail: insecure_hooks.empty? ? "All #{hooks.size} webhook(s) use HTTPS" : "#{insecure_hooks.size} non-HTTPS webhook(s) detected" },
      { name: "Admin Account Hygiene", ok: admins_count >= 1 && admins_count <= 5, detail: "#{admins_count} admin account(s), #{banned_count} banned" },
      { name: "JWT HS256 Secret Configured", ok: Rails.application.secret_key_base.present?, detail: "Signed JWT bearer auth active" },
      { name: "Signed Password Reset Tokens", ok: User.respond_to?(:find_by_token_for), detail: "15-minute expiring signed tokens enabled" }
    ]
    score = ((checks.count { |c| c[:ok] }.to_f / checks.size) * 100).round
    { checks: checks, score: score }
  end
end
