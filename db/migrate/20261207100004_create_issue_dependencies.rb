class CreateIssueDependencies < ActiveRecord::Migration[8.1]
  def change
    create_table :issue_dependencies do |t|
      t.references :issue, null: false, foreign_key: true
      t.references :blocker, null: false, foreign_key: { to_table: :issues }

      t.timestamps
    end

    add_index :issue_dependencies, [ :issue_id, :blocker_id ], unique: true
  end
end
