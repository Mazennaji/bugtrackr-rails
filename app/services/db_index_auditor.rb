class DbIndexAuditor
  def call
    conn = ActiveRecord::Base.connection
    findings = []

    conn.tables.sort.each do |table|
      indexed_cols = conn.indexes(table).flat_map(&:columns).uniq
      fk_cols = conn.columns(table).map(&:name).select { |c| c.end_with?("_id") }
      fk_cols.each do |col|
        findings << { table: table, column: col, indexed: indexed_cols.include?(col) }
      end
    end

    {
      total_fk_columns: findings.size,
      missing_count: findings.count { |f| !f[:indexed] },
      findings: findings
    }
  end
end
