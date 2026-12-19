require "test_helper"

class VueIsometriqueTest < ActiveSupport::TestCase
  def vue(**attrs) = VueIsometrique.new(ConfigurationCuisine.new(**attrs))

  test "la projection isométrique : x descend à droite, y à gauche, z monte" do
    assert_equal [ 0.0, 0.0 ], VueIsometrique.projeter(0, 0, 0)
    x, y = VueIsometrique.projeter(100, 0, 0)
    assert_operator x, :>, 0
    assert_operator y, :>, 0
    x, y = VueIsometrique.projeter(0, 100, 0)
    assert_operator x, :<, 0
    assert_operator y, :>, 0
    _, y0 = VueIsometrique.projeter(10, 10, 0)
    _, y1 = VueIsometrique.projeter(10, 10, 90)
    assert_equal 90, (y0 - y1).round
  end

  test "une boîte par pièce de l'implantation, plus la hotte" do
    cfg = ConfigurationCuisine.new(forme: "droite", a: 360)
    v = VueIsometrique.new(cfg)
    pieces = cfg.runs.sum { |r| r.items.size }
    assert_equal pieces + 1, v.boites.size
    assert_equal 1, v.boites.count { |b| b.genre == :hotte }
  end

  test "pas de hotte si l'option est décochée" do
    assert_equal 0, vue(forme: "droite", a: 360, hotte: false).boites.count { |b| b.genre == :hotte }
  end

  test "les boîtes sont triées de la plus éloignée à la plus proche, hotte en dernier" do
    boites = vue(forme: "U", a: 360, b: 260, c: 220).boites
    meubles = boites.reject { |b| b.genre == :hotte }
    assert_equal meubles.map(&:centre_profondeur), meubles.map(&:centre_profondeur).sort
    assert_equal :hotte, boites.last.genre
  end

  test "chaque boîte a trois faces à quatre points chacune" do
    v = vue(forme: "L", a: 300, b: 240)
    v.boites.each do |b|
      faces = v.faces(b)
      assert_equal %i[side front top], faces.map(&:first)
      assert(faces.all? { |_, pts| pts.size == 4 })
    end
  end

  test "l'évier a une cuve et la plaque quatre feux" do
    v = vue(forme: "droite", a: 360)
    assert_equal [ "cuve" ], v.decors(v.boites.find { |b| b.genre == :evier }).map(&:first)
    assert_equal %w[feu] * 4, v.decors(v.boites.find { |b| b.genre == :plaque }).map(&:first)
    assert_empty v.decors(v.boites.find { |b| b.genre == :caisson })
  end

  test "la hotte est collée au mur derrière la plaque" do
    cfg = ConfigurationCuisine.new(forme: "droite", a: 360)
    v = VueIsometrique.new(cfg)
    hotte = v.boites.find { |b| b.genre == :hotte }
    plaque = v.boites.find { |b| b.genre == :plaque }
    assert_equal 0, hotte.y
    assert_equal plaque.x, hotte.x
    assert_equal 150, hotte.z0
  end

  test "le cadre englobe tout le dessin, sans valeur absurde" do
    x0, y0, w, h = vue(forme: "U", a: 360, b: 260, c: 220).viewbox.split.map(&:to_i)
    assert_operator w, :>, 0
    assert_operator h, :>, 0
    assert_operator x0, :<, 0
    assert_operator y0, :<, 0
  end

  test "configuration invalide : rien à dessiner" do
    v = vue(a: 10)
    assert v.vide?
    assert_equal "0 0 100 100", v.viewbox
  end

  test "les murs : le fond toujours, le mur de gauche seulement en L et en U" do
    assert_equal [ :fond ], vue(forme: "droite", a: 300).murs.map(&:first)
    assert_equal [ :fond, :gauche ], vue(forme: "L", a: 300, b: 240).murs.map(&:first)
    assert_equal [ :fond, :gauche ], vue(forme: "U", a: 300, b: 240, c: 240).murs.map(&:first)
    assert_empty vue(a: 10).murs
  end
end
