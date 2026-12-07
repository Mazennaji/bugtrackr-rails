class CreateWorklogs < ActiveRecord::Migration[8.1]
  def change
    create_table :worklogs do |t|
      t.references :issue, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :minutes, null: false
      t.text :note
      t.datetime :logged_at, null: false

      t.timestamps
    end

    add_index :worklogs, [ :issue_id, :logged_at ]
  end
end
