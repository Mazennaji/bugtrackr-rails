class SchemaVersionChecker
  def call
    conn = ActiveRecord::Base.connection
    versions = conn.select_values("SELECT version FROM schema_migrations ORDER BY version DESC")
    {
      migration_count: versions.size,
      latest_version: versions.first || "none",
      table_count: conn.tables.size,
      recent_versions: versions.first(10)
    }
  end
end
