class RuntimeDiagnosticsInspector
  def call
    {
      environment: Rails.env,
      platform: RUBY_PLATFORM,
      engine_version: RUBY_VERSION,
      framework_version: Rails.version,
      database_adapter: ActiveRecord::Base.connection.adapter_name,
      storage_service: ActiveStorage::Blob.service.class.name,
      timezone: Time.zone.name,
      pid: Process.pid
    }
  end
end
