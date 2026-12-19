class CreateTaches < ActiveRecord::Migration[8.1]
  def change
    create_table :taches do |t|
      t.references :logement, null: false, foreign_key: true
      t.string :libelle
      t.string :categorie
      t.boolean :fait, null: false, default: false
      t.datetime :fait_le

      t.timestamps
    end
  end
end
