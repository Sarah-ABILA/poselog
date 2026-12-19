class CreateLogements < ActiveRecord::Migration[8.1]
  def change
    create_table :logements do |t|
      t.references :chantier, null: false, foreign_key: true
      t.string :reference, null: false
      t.integer :etage

      t.timestamps
    end
  end
end
