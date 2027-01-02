class ForeignKeyAuditor
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort
    entries = tables.flat_map do |table|
      conn.foreign_keys(table).map do |fk|
        {
          from_table: fk.from_table,
          column: fk.column,
          to_table: fk.to_table,
          on_delete: fk.on_delete.to_s.presence || "restrict"
        }
      end
    end

    {
      table_count: tables.size,
      foreign_key_count: entries.size,
      entries: entries
    }
  end
end
