class DbTableStatsInspector
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort.map do |table_name|
      quoted = conn.quote_table_name(table_name)
      rows = conn.select_value("SELECT COUNT(*) FROM #{quoted}").to_i
      cols = conn.columns(table_name).size
      { table: table_name, rows: rows, columns: cols }
    end

    {
      adapter: conn.adapter_name,
      table_count: tables.size,
      total_rows: tables.sum { |t| t[:rows] },
      tables: tables
    }
  end
end
