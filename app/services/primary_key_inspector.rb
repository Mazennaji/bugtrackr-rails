class PrimaryKeyInspector
  def call
    conn = ActiveRecord::Base.connection
    entries = conn.tables.sort.map do |table|
      pk = conn.primary_key(table)
      col = pk ? conn.columns(table).find { |c| c.name == pk } : nil
      { table: table, primary_key: pk || "(none)", sql_type: col&.sql_type || "-" }
    end

    { table_count: entries.size, entries: entries }
  end
end
