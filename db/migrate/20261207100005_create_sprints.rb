class CreateSprints < ActiveRecord::Migration[8.1]
  def change
    create_table :sprints do |t|
      t.references :project, null: false, foreign_key: true
      t.string :name, null: false
      t.text :goal
      t.string :status, null: false, default: "planned"
      t.datetime :starts_at
      t.datetime :ends_at

      t.timestamps
    end

    add_index :sprints, [ :project_id, :status ]
  end
end
