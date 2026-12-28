class TechDossierExporter
  def initialize(project: nil)
    @project = project
  end

  def call
    runtime = RuntimeDiagnosticsInspector.new.call
    schema = SchemaHealthInspector.new.call
    sec = SecurityPostureAuditor.new(project: @project).call
    integrity = DataIntegrityChecker.new.call
    cache = CacheHealthInspector.new.call

    lines = [
      "# BugTrackr Technical & Operations Dossier",
      "Generated: #{Time.current.utc.strftime('%Y-%m-%d %H:%M UTC')}",
      "",
      "- **Environment**: #{runtime[:environment]} (#{runtime[:platform]})",
      "- **Database**: #{schema[:adapter]} (#{schema[:total_tables]} tables, #{schema[:total_rows]} rows)",
      "- **Cache Store**: #{cache[:cache_store]} (#{cache[:latency_ms]}ms)",
      "- **Security Posture Score**: #{sec[:score]}%",
      "- **Data Integrity Healthy**: #{integrity[:healthy]}"
    ]

    { markdown: lines.join("\n"), security_score: sec[:score], integrity_healthy: integrity[:healthy] }
  end
end
