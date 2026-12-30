class ColumnTypeDistribution
  def call
    conn = ActiveRecord::Base.connection
    counts = Hash.new(0)

    conn.tables.each do |table|
      conn.columns(table).each do |col|
        counts[col.type.to_s] += 1
      end
    end

    sorted = counts.sort_by { |_, v| -v }.to_h
    { total_columns: sorted.values.sum, types: sorted }
  end
end
