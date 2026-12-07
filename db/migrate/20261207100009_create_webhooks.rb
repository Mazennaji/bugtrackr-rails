class CreateWebhooks < ActiveRecord::Migration[8.1]
  def change
    create_table :webhooks do |t|
      t.references :project, null: false, foreign_key: true
      t.string :url, null: false
      t.string :secret, null: false
      t.string :events, array: true, default: [], null: false
      t.boolean :active, default: true, null: false

      t.timestamps
    end
  end
end
