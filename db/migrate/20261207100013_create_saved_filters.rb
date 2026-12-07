class CreateSavedFilters < ActiveRecord::Migration[8.1]
  def change
    create_table :saved_filters do |t|
      t.references :project, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.jsonb :query_params, null: false, default: {}
      t.boolean :shared, null: false, default: false

      t.timestamps
    end

    add_index :saved_filters, [ :project_id, :user_id ]
  end
end
