# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_19_180001) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "chantiers", force: :cascade do |t|
    t.string "nom", null: false
    t.string "client"
    t.string "adresse"
    t.string "type_ouvrage"
    t.date "date_debut"
    t.date "date_fin_prevue"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "devis", force: :cascade do |t|
    t.integer "chantier_id", null: false
    t.string "numero"
    t.string "objet", null: false
    t.string "statut", default: "brouillon", null: false
    t.date "valide_jusqu_au"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chantier_id"], name: "index_devis_on_chantier_id"
    t.index ["numero"], name: "index_devis_on_numero", unique: true
  end

  create_table "lignes_devis", force: :cascade do |t|
    t.integer "devis_id", null: false
    t.string "designation", null: false
    t.decimal "quantite", precision: 10, scale: 2, default: "1.0", null: false
    t.string "unite", default: "u", null: false
    t.integer "prix_unitaire_cents", null: false
    t.decimal "tva_taux", precision: 4, scale: 1, default: "10.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["devis_id"], name: "index_lignes_devis_on_devis_id"
  end

  create_table "logements", force: :cascade do |t|
    t.integer "chantier_id", null: false
    t.string "reference", null: false
    t.integer "etage"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chantier_id"], name: "index_logements_on_chantier_id"
  end

  create_table "reserves", force: :cascade do |t|
    t.integer "logement_id", null: false
    t.text "description"
    t.string "gravite", default: "mineure", null: false
    t.string "categorie"
    t.string "statut", default: "ouverte", null: false
    t.string "resume_ia"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["logement_id"], name: "index_reserves_on_logement_id"
  end

  create_table "taches", force: :cascade do |t|
    t.integer "logement_id", null: false
    t.string "libelle"
    t.string "categorie"
    t.boolean "fait", default: false, null: false
    t.datetime "fait_le"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["logement_id"], name: "index_taches_on_logement_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "devis", "chantiers"
  add_foreign_key "lignes_devis", "devis"
  add_foreign_key "logements", "chantiers"
  add_foreign_key "reserves", "logements"
  add_foreign_key "taches", "logements"
end
