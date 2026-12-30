class SchemaDdlExporter
  def call
    conn = ActiveRecord::Base.connection
    statements = conn.tables.sort.map do |table|
      cols = conn.columns(table).map do |col|
        nullable = col.null ? "" : " NOT NULL"
        "  #{col.name} #{col.sql_type}#{nullable}"
      end
      "CREATE TABLE #{table} (\n#{cols.join(",\n")}\n);"
    end

    { table_count: statements.size, ddl: statements.join("\n\n") }
  end
end
