class CreateSubtasks < ActiveRecord::Migration[8.1]
  def change
    create_table :subtasks do |t|
      t.references :issue, null: false, foreign_key: true
      t.string :title, null: false
      t.boolean :completed, null: false, default: false
      t.integer :position, null: false, default: 1

      t.timestamps
    end

    add_index :subtasks, [ :issue_id, :position ]
  end
end
