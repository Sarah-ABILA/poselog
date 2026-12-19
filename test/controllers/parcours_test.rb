require "test_helper"

class ParcoursTest < ActionDispatch::IntegrationTest
  test "création d'un chantier puis d'un logement" do
    post chantiers_path, params: { chantier: { nom: "Hôtel test", type_ouvrage: "hotel" } }
    chantier = Chantier.find_by!(nom: "Hôtel test")
    assert_redirected_to chantier

    post chantier_logements_path(chantier), params: { logement: { reference: "B-12", etage: 1 } }
    assert_redirected_to Logement.last
    assert_equal "B-12", Logement.last.reference
  end

  test "chantier invalide : formulaire réaffiché" do
    post chantiers_path, params: { chantier: { nom: "", type_ouvrage: "hotel" } }
    assert_response :unprocessable_entity
  end

  test "une réserve est classée automatiquement et se lève" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    post logement_reserves_path(logement), params: { reserve: { description: "Fuite sous l'évier de la cuisine", gravite: "" } }
    reserve = logement.reserves.last
    assert_equal "bloquante", reserve.gravite
    assert_equal "cuisine", reserve.categorie

    patch lever_reserve_path(reserve)
    assert_equal "levee", reserve.reload.statut
  end

  test "la gravité choisie à la main l'emporte sur l'IA" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    post logement_reserves_path(logement), params: { reserve: { description: "Fuite sous l'évier", gravite: "mineure" } }
    assert_equal "mineure", logement.reserves.last.gravite
  end

  test "le formulaire de réserve propose la gravité automatique par défaut" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    get logement_path(logement)
    assert_select "select[name='reserve[gravite]'] option[selected][value='']", count: 1
    assert_select "select[name='reserve[gravite]'] option[selected]", count: 1
  end

  test "cocher une tâche" do
    tache = creer_chantier.logements.create!(reference: "A-1").taches.first
    patch basculer_tache_path(tache)
    assert tache.reload.fait
  end

  test "le PV de réception s'affiche" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    get pv_logement_path(logement)
    assert_response :success
    assert_includes response.body, "Procès-verbal de réception"
    assert_includes response.body, "Réception non prononcée"
    assert_match(/#{I18n.l(Date.current, format: :long)}/, response.body)
    assert_no_match(/December|January|February/, response.body)
  end

  test "mot de passe exigé quand il est configuré" do
    ENV["POSELOG_PASSWORD"] = "secret-test"
    get root_path
    assert_response :unauthorized
    get root_path, headers: { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("x", "secret-test") }
    assert_response :success
  ensure
    ENV.delete("POSELOG_PASSWORD")
  end

  test "image refusée si ce n'est pas une image" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    fichier = fixture_file_upload("script.txt", "text/plain")
    post logement_reserves_path(logement), params: { reserve: { description: "Rayure", photo: fichier } }
    assert_equal 0, logement.reserves.count
  end

  # Remplace temporairement la lecture de photo par l'IA : un résultat ou une erreur.
  def avec_photo_classee(resultat)
    original = ReserveClassifier.method(:depuis_photo)
    ReserveClassifier.define_singleton_method(:depuis_photo) { |*, **| resultat.is_a?(Exception) ? raise(resultat) : resultat }
    yield
  ensure
    ReserveClassifier.define_singleton_method(:depuis_photo, original)
  end

  test "une photo seule : l'IA décrit le défaut, la réserve est créée" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    proposition = ReserveClassifier::Result.new(categorie: "salle_de_bains", gravite: "bloquante", resume: "Fuite visible sous la vasque", source: :ia_photo)
    avec_photo_classee(proposition) do
      post logement_reserves_path(logement), params: { reserve: { description: "", gravite: "", photo: fixture_file_upload("defaut.png", "image/png") } }
    end
    reserve = logement.reserves.last
    assert_equal [ "Fuite visible sous la vasque", "salle_de_bains", "bloquante" ], [ reserve.description, reserve.categorie, reserve.gravite ]
    assert reserve.photo.attached?
    follow_redirect!
    assert_select ".flash.ok", /relis-la/
  end

  test "une photo seule que l'IA ne peut pas lire : aucune réserve, message clair" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    avec_photo_classee(ReserveClassifier::PhotoIllisible.new("Sans clé API, l'IA ne peut pas lire la photo : décris le défaut avec des mots.")) do
      post logement_reserves_path(logement), params: { reserve: { description: "", photo: fixture_file_upload("defaut.png", "image/png") } }
    end
    assert_equal 0, logement.reserves.count
    follow_redirect!
    assert_select ".flash.ko", /Sans clé API/
  end

  test "description et photo : la description est utilisée, la photo n'est pas envoyée à l'IA" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    avec_photo_classee(RuntimeError.new("ne doit pas être appelé")) do
      post logement_reserves_path(logement), params: { reserve: { description: "Rayure sur le plan de travail", photo: fixture_file_upload("defaut.png", "image/png") } }
    end
    assert_equal "Rayure sur le plan de travail", logement.reserves.last.description
    assert logement.reserves.last.photo.attached?
  end

  test "la gravité choisie à la main l'emporte aussi avec une photo seule" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    proposition = ReserveClassifier::Result.new(categorie: "cuisine", gravite: "bloquante", resume: "Meuble cassé", source: :ia_photo)
    avec_photo_classee(proposition) do
      post logement_reserves_path(logement), params: { reserve: { description: "", gravite: "mineure", photo: fixture_file_upload("defaut.png", "image/png") } }
    end
    assert_equal "mineure", logement.reserves.last.gravite
  end

  test "ni description ni photo : rien n'est créé" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    post logement_reserves_path(logement), params: { reserve: { description: "" } }
    assert_equal 0, logement.reserves.count
  end

  test "la photo d'une réserve se charge réellement" do
    logement = creer_chantier.logements.create!(reference: "A-1")
    reserve = logement.reserves.new(description: "Rayure", gravite: "mineure", categorie: "cuisine")
    reserve.photo.attach(io: File.open(file_fixture("defaut.png")), filename: "defaut.png", content_type: "image/png")
    reserve.save!

    get logement_path(logement)
    assert_select "img.photo[src]"
    get rails_blob_path(reserve.photo, only_path: true)
    follow_redirect!
    assert_response :success
    assert_equal "image/png", response.media_type
  end
end
