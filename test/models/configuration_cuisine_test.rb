require "test_helper"

class ConfigurationCuisineTest < ActiveSupport::TestCase
  def config(**attrs) = ConfigurationCuisine.new(**attrs)

  test "le découpage comble au mieux avec le moins de caissons" do
    largeurs, reste = ConfigurationCuisine.decouper(300)
    assert_equal 300, largeurs.sum + reste
    assert_equal 0, reste
    assert_equal 4, largeurs.size # le minimum possible avec ces largeurs (ex. 90+90+90+30)
    assert_equal largeurs.sort.reverse, largeurs
  end

  test "un reste inférieur au plus petit caisson devient une joue" do
    largeurs, reste = ConfigurationCuisine.decouper(20)
    assert_empty largeurs
    assert_equal 20, reste
    largeurs, reste = ConfigurationCuisine.decouper(121)
    assert_equal 121, largeurs.sum + reste
    assert_operator reste, :<, 30
  end

  test "toute longueur valide est entièrement couverte, sans dépasser" do
    (120..1000).step(7).each do |l|
      largeurs, reste = ConfigurationCuisine.decouper(l)
      assert_equal l, largeurs.sum + reste, "longueur #{l}"
      assert_operator reste, :<, 30, "longueur #{l}"
    end
  end

  test "cuisine linéaire : évier, lave-vaisselle et plaque sont placés" do
    c = config(forme: "droite", a: 360)
    assert c.valid?
    items = c.runs.first.items
    assert_equal :evier, items.first.genre
    assert_equal :lave_vaisselle, items.second.genre
    assert_equal :plaque, items.last.genre
    assert_equal 360, items.sum(&:largeur)
    assert_empty c.avertissements
  end

  test "en L et en U les retours perdent la profondeur du mur de fond" do
    l = config(forme: "L", a: 300, b: 240)
    assert_equal [ 300, 180 ], l.runs.map(&:longueur)
    u = config(forme: "U", a: 300, b: 240, c: 200)
    assert_equal [ 300, 180, 140 ], u.runs.map(&:longueur)
    assert_equal 620, u.longueur_totale_cm
    [ l, u ].each { |cfg| cfg.runs.each { |r| assert_equal r.longueur, r.items.sum(&:largeur) } }
  end

  test "évier et plaque trop proches : avertissement" do
    c = config(forme: "droite", a: 220)
    assert c.valid?
    assert c.avertissements.any? { |m| m.include?("entre l'évier et la plaque") }
  end

  test "un mur trop court pour l'évier est signalé" do
    c = config(forme: "droite", a: 120, evier: true, lave_vaisselle: false, plaque: false, hotte: false)
    assert c.valid?
    assert_equal 1, c.nomenclature[:evier]
    # 120 est assez : un mur plus court est refusé par la validation
    assert_not config(a: 100).valid?
  end

  test "validations : forme, longueurs, hotte sans plaque, lave-vaisselle sans évier" do
    assert_not config(forme: "rond").valid?
    assert_not config(a: 50).valid?
    assert_not config(a: 5000).valid?
    assert_not config(forme: "L", b: 10).valid?
    assert_not config(forme: "U", c: 10).valid?
    assert_not config(plaque: false, hotte: true).valid?
    assert_not config(evier: false, lave_vaisselle: true).valid?
    assert config(forme: "droite", b: 10, c: 10).valid? # b et c ignorés hors L/U
  end

  test "la nomenclature compte les caissons par largeur" do
    n = config(forme: "droite", a: 360).nomenclature
    assert_equal 1, n[:evier]
    assert_equal 1, n[:plaque]
    assert_equal 1, n[:lave_vaisselle]
    assert_equal 360 - 80 - 60 - 60, n[:caissons].sum { |w, nb| w * nb } + n[:joues].sum
  end

  test "les lignes de devis viennent du catalogue avec les bonnes quantités" do
    c = config(forme: "droite", a: 360, depose: true)
    lignes = c.lignes_devis.to_h
    assert_equal 3.6.to_d, lignes["cuisine_meubles"]
    assert_equal 3.6.to_d, lignes["plan_travail"]
    assert_equal 3.6.to_d, lignes["credence"]
    assert_equal 1, lignes["evier_robinet"]
    assert_equal 3, lignes["electromenager"] # plaque + lave-vaisselle + hotte
    assert_equal 1, lignes["depose"]
    assert_equal 1, lignes["deplacement"]
    assert(c.lignes_devis.all? { |code, _| Prestation.par_code(code) })
  end

  test "sans options, seules les lignes de base restent" do
    c = config(a: 240, evier: false, lave_vaisselle: false, plaque: false, hotte: false, credence: false)
    assert_equal %w[cuisine_meubles plan_travail deplacement], c.lignes_devis.map(&:first)
  end

  test "une configuration invalide ne produit ni ligne ni plan" do
    c = config(a: 10)
    assert_empty c.lignes_devis
    assert_empty c.runs
  end

  test "l'estimation est la somme des lignes au prix du catalogue" do
    c = config(a: 300, evier: false, lave_vaisselle: false, plaque: false, hotte: false, credence: false)
    attendu = (3 * 9500) + (3 * 7800) + 4500
    assert_equal attendu, c.estimation_ht_cents
  end

  test "aux angles, un caisson d'angle : jamais d'évier ni de plaque dans un coin" do
    l = config(forme: "L", a: 300, b: 240)
    assert_equal :coin, l.runs.first.items.first.genre
    assert_equal 1, l.nomenclature[:coins]

    u = config(forme: "U", a: 360, b: 260, c: 220)
    fond = u.runs.first.items
    assert_equal %i[coin coin], [ fond.first.genre, fond.last.genre ]
    assert_equal 2, u.nomenclature[:coins]
    assert_equal 360, fond.sum(&:largeur)
    assert_not_includes [ :evier, :plaque ], fond.first.genre
    assert_not_includes [ :evier, :plaque ], fond.last.genre

    assert_equal 0, config(forme: "droite", a: 300).nomenclature[:coins]
  end

  test "le coin ne change pas les quantités du devis : 300 + (320 - 60) cm" do
    assert_equal 5.6.to_d, config(forme: "L", a: 300, b: 320).lignes_devis.to_h["cuisine_meubles"]
  end
end
