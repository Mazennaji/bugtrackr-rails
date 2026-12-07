class AddSprintToIssues < ActiveRecord::Migration[8.1]
  def change
    add_reference :issues, :sprint, null: true, foreign_key: true
  end
end
