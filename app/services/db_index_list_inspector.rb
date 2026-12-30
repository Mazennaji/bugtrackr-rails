class DbIndexListInspector
  def call
    conn = ActiveRecord::Base.connection
    indexes = conn.tables.sort.flat_map do |table|
      conn.indexes(table).map do |idx|
        { table: table, name: idx.name, unique: idx.unique, columns: idx.columns }
      end
    end

    { total_indexes: indexes.size, unique_count: indexes.count { |i| i[:unique] }, indexes: indexes }
  end
end
