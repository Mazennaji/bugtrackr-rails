class IndexCoverageAuditor
  def call
    conn = ActiveRecord::Base.connection
    tables = conn.tables.sort
    total_indexes = 0

    entries = tables.map do |table|
      indexes = conn.indexes(table)
      total_indexes += indexes.size
      {
        table: table,
        index_count: indexes.size,
        unique_count: indexes.count(&:unique),
        names: indexes.map(&:name)
      }
    end

    {
      table_count: tables.size,
      total_indexes: total_indexes,
      entries: entries
    }
  end
end
