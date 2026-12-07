class CreateIssueTemplates < ActiveRecord::Migration[8.1]
  def change
    create_table :issue_templates do |t|
      t.references :project, null: false, foreign_key: true
      t.string :name, null: false
      t.string :title_prefix
      t.text :description_template
      t.string :default_priority, default: "medium"

      t.timestamps
    end

    add_index :issue_templates, [ :project_id, :name ], unique: true
  end
end
