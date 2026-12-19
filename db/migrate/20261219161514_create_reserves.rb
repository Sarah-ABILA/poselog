class CreateReserves < ActiveRecord::Migration[8.1]
  def change
    create_table :reserves do |t|
      t.references :logement, null: false, foreign_key: true
      t.text :description
      t.string :gravite, null: false, default: "mineure"
      t.string :categorie
      t.string :statut, null: false, default: "ouverte"
      t.string :resume_ia

      t.timestamps
    end
  end
end
