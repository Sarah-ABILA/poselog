require "test_helper"

class ConfigurateurTest < ActionDispatch::IntegrationTest
  setup { @chantier = creer_chantier }

  test "la page s'affiche avec une configuration par défaut" do
    get chantier_configurateur_path(@chantier)
    assert_response :success
    assert_select "svg.plan rect.piece"
    assert_select "rect.piece.evier", 1
    assert_select "rect.piece.plaque", 1
    assert_includes response.body, "Nomenclature"
  end

  test "le plan suit les paramètres : en L il y a deux murs" do
    get chantier_configurateur_path(@chantier, cfg: { forme: "L", a: "300", b: "240", evier: "1", plaque: "1", lave_vaisselle: "0", hotte: "0", credence: "0", depose: "0" })
    assert_response :success
    assert_select "svg.plan"
    assert_includes response.body, "300 cm"
  end

  test "des valeurs invalides affichent un message en français et aucun plan" do
    get chantier_configurateur_path(@chantier, cfg: { forme: "droite", a: "30" })
    assert_response :success
    assert_select ".flash.ko", /Le mur du fond/
    assert_select "svg.plan", 0
  end

  test "une forme inconnue ou du texte dans une longueur ne provoque pas d'erreur serveur" do
    get chantier_configurateur_path(@chantier, cfg: { forme: "<script>", a: "abc" })
    assert_response :success
    assert_select "svg.plan", 0
    assert_no_match(/<script>/, response.body) # la valeur saisie est échappée, rien n'est injecté
  end

  test "la configuration devient un devis de pose en brouillon avec les prix du catalogue" do
    assert_difference -> { Devis.count }, 1 do
      post devis_chantier_configurateur_path(@chantier), params: { cfg: { forme: "droite", a: "360", evier: "1", plaque: "1", lave_vaisselle: "1", hotte: "1", credence: "1", depose: "0" } }
    end
    devis = Devis.order(:id).last
    assert_redirected_to devis_path(devis)
    assert devis.brouillon?
    assert_match(/360/, devis.objet)
    assert_equal 6, devis.lignes.count # meubles, plan, crédence, évier, électroménager, déplacement
    meubles = devis.lignes.find_by(unite: "ml", designation: Prestation.par_code("cuisine_meubles").libelle)
    assert_equal 3.6.to_d, meubles.quantite
    assert_equal Prestation.par_code("cuisine_meubles").prix_cents, meubles.prix_unitaire_cents
  end

  test "une configuration invalide ne crée aucun devis" do
    assert_no_difference -> { Devis.count } do
      post devis_chantier_configurateur_path(@chantier), params: { cfg: { forme: "droite", a: "30" } }
    end
    assert_redirected_to chantier_configurateur_path(@chantier, cfg: { forme: "droite", a: "30" })
  end

  test "le chantier propose le configurateur" do
    get chantier_path(@chantier)
    assert_select "a[href=?]", chantier_configurateur_path(@chantier)
  end

  test "la vue en volume s'affiche avec le plan" do
    get chantier_configurateur_path(@chantier)
    assert_select "svg.iso polygon.face.top"
    assert_select "svg.iso polygon.hotte"
    assert_select "svg.iso polygon.decor.feu", 4
  end

  test "pas de vue en volume quand la configuration est invalide" do
    get chantier_configurateur_path(@chantier, cfg: { forme: "droite", a: "30" })
    assert_select "svg.iso", 0
  end

  test "la dictée préremplit le configurateur et affiche le plan" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    post dictee_chantier_configurateur_path(@chantier), params: { texte: "cuisine en L, mur du fond trois mètres vingt, retour gauche deux mètres quarante, sans hotte" }
    assert_response :redirect
    follow_redirect!
    assert_select ".flash.ok", /par règles/
    assert_select "input[name='cfg[a]'][value='320']"
    assert_select "input[name='cfg[b]'][value='240']"
    assert_select "svg.plan"
    assert_select "input#cfg_hotte[checked]", 0
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end

  test "une mesure oubliée est signalée dans le message" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    post dictee_chantier_configurateur_path(@chantier), params: { texte: "cuisine en L, mur du fond 3 m" }
    follow_redirect!
    assert_select ".flash.ok", /mur de gauche/
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end

  test "une dictée sans mesure ne casse rien et explique quoi dire" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    post dictee_chantier_configurateur_path(@chantier), params: { texte: "une belle cuisine moderne" }
    follow_redirect!
    assert_select ".flash.ko", /aucune mesure/
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end

  test "la dictée n'enregistre rien en base" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    assert_no_difference -> { Devis.count } do
      post dictee_chantier_configurateur_path(@chantier), params: { texte: "mur du fond 3 m" }
    end
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end
end
