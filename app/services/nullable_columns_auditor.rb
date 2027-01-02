class NullableColumnsAuditor
  def call
    conn = ActiveRecord::Base.connection
    findings = []

    conn.tables.sort.each do |table|
      conn.columns(table).each do |col|
        next if %w[id created_at updated_at].include?(col.name)
        next unless col.null

        findings << { table: table, column: col.name, sql_type: col.sql_type }
      end
    end

    { nullable_count: findings.size, findings: findings.first(60) }
  end
end
