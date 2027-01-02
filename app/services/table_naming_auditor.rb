class TableNamingAuditor
  SNAKE_CASE = /\A[a-z][a-z0-9_]*\z/

  def call
    tables = ActiveRecord::Base.connection.tables.sort
    entries = tables.map do |t|
      { table: t, snake_case: t.match?(SNAKE_CASE), length: t.length }
    end

    {
      table_count: entries.size,
      compliant_count: entries.count { |e| e[:snake_case] },
      entries: entries
    }
  end
end
