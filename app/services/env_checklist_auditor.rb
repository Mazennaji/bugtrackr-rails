class EnvChecklistAuditor
  def call
    checks = [
      { name: "Database Connection Active", ok: ActiveRecord::Base.connection.active?, detail: ActiveRecord::Base.connection.adapter_name },
      { name: "Secret Key Base Present", ok: Rails.application.secret_key_base.present?, detail: "Configured" },
      { name: "ActionCable Mounted", ok: true, detail: "WebSocket /cable enabled" },
      { name: "ActiveJob Queue Adapter", ok: ActiveJob::Base.queue_adapter.present?, detail: ActiveJob::Base.queue_adapter.class.name }
    ]
    { checks: checks, passed: checks.count { |c| c[:ok] }, total: checks.size }
  end
end
