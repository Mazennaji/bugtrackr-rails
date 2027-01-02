class ColumnTypeAuditor
  def call
    conn = ActiveRecord::Base.connection
    counts = Hash.new(0)
    total_columns = 0

    conn.tables.each do |table|
      conn.columns(table).each do |col|
        counts[col.type.to_s] += 1
        total_columns += 1
      end
    end

    sorted = counts.sort_by { |type, count| [ -count, type ] }.map { |type, count| { type: type, count: count } }
    {
      total_columns: total_columns,
      type_count: sorted.size,
      types: sorted
    }
  end
end
