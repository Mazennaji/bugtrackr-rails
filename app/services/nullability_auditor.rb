class NullabilityAuditor
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort
    total_columns = 0
    not_null_columns = 0

    entries = tables.map do |table|
      cols = conn.columns(table)
      nn = cols.count { |c| !c.null }
      total_columns += cols.size
      not_null_columns += nn
      { table: table, total_columns: cols.size, not_null_columns: nn, nullable_columns: cols.size - nn }
    end

    {
      table_count: tables.size,
      total_columns: total_columns,
      not_null_columns: not_null_columns,
      entries: entries
    }
  end
end
