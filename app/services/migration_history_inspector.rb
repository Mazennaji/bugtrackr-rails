class MigrationHistoryInspector
  def call
    versions = ActiveRecord::Base.connection.select_values(
      "SELECT version FROM schema_migrations ORDER BY version DESC"
    )
    {
      total_count: versions.size,
      latest_version: versions.first,
      recent_versions: versions.first(25)
    }
  end
end
