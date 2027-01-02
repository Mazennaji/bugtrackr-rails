class TimestampColumnsAuditor
  def call
    conn = ActiveRecord::Base.connection
    entries = conn.tables.sort.map do |table|
      cols = conn.columns(table).map(&:name)
      {
        table: table,
        has_created_at: cols.include?("created_at"),
        has_updated_at: cols.include?("updated_at")
      }
    end

    {
      table_count: entries.size,
      fully_audited: entries.count { |e| e[:has_created_at] && e[:has_updated_at] },
      entries: entries
    }
  end
end
