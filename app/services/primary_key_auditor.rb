class PrimaryKeyAuditor
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort
    entries = tables.map do |table|
      pk = conn.primary_key(table)
      { table: table, primary_key: pk || "none", has_pk: !pk.nil? }
    end

    {
      table_count: entries.size,
      with_pk_count: entries.count { |e| e[:has_pk] },
      entries: entries
    }
  end
end
