require "json"

class TableSnapshotCollector
  def call
    conn = ActiveRecord::Base.connection
    counts = conn.tables.sort.each_with_object({}) do |table, h|
      quoted = conn.quote_table_name(table)
      h[table] = conn.select_value("SELECT COUNT(*) FROM #{quoted}").to_i
    end

    {
      captured_at: Time.current.utc.iso8601,
      table_count: counts.size,
      counts: counts,
      json: JSON.pretty_generate(counts)
    }
  end
end
