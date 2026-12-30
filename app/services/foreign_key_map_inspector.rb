class ForeignKeyMapInspector
  def call
    conn = ActiveRecord::Base.connection
    relations = conn.tables.sort.flat_map do |table|
      conn.foreign_keys(table).map do |fk|
        { from_table: fk.from_table, column: fk.column, to_table: fk.to_table }
      end
    end

    { total_foreign_keys: relations.size, foreign_keys: relations }
  end
end
