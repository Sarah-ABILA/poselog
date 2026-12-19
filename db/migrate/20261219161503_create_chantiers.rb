class CreateChantiers < ActiveRecord::Migration[8.1]
  def change
    create_table :chantiers do |t|
      t.string :nom, null: false
      t.string :client
      t.string :adresse
      t.string :type_ouvrage
      t.date :date_debut
      t.date :date_fin_prevue

      t.timestamps
    end
  end
end
