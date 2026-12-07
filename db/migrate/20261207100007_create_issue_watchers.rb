class CreateIssueWatchers < ActiveRecord::Migration[8.1]
  def change
    create_table :issue_watchers do |t|
      t.references :issue, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    add_index :issue_watchers, [ :issue_id, :user_id ], unique: true
  end
end
