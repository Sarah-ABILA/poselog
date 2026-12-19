class CreateDevis < ActiveRecord::Migration[8.1]
  def change
    create_table :devis do |t|
      t.references :chantier, null: false, foreign_key: true
      t.string :numero
      t.string :objet, null: false
      t.string :statut, null: false, default: "brouillon"
      t.date :valide_jusqu_au

      t.timestamps
    end
    add_index :devis, :numero, unique: true

    create_table :lignes_devis do |t|
      t.references :devis, null: false, foreign_key: true
      t.string :designation, null: false
      t.decimal :quantite, precision: 10, scale: 2, null: false, default: 1
      t.string :unite, null: false, default: "u"
      t.integer :prix_unitaire_cents, null: false
      t.decimal :tva_taux, precision: 4, scale: 1, null: false, default: 10

      t.timestamps
    end
  end
end
