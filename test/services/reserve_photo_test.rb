require "test_helper"

class ReservePhotoTest < ActiveSupport::TestCase
  FauxClient = Struct.new(:reponse, :vu) do
    def message(**args)
      self.vu = args
      reponse.respond_to?(:call) ? reponse.call : reponse
    end
  end

  def fichier(nom: "defaut.png", type: "image/png")
    Rack::Test::UploadedFile.new(file_fixture(nom), type).then do |f|
      ActionDispatch::Http::UploadedFile.new(tempfile: f.tempfile, filename: nom, type: type)
    end
  end

  OK = '{"defaut_visible":true,"categorie":"cuisine","gravite":"majeure","resume":"Rayure profonde sur la façade du meuble haut"}'.freeze

  test "la photo est décrite et classée par l'IA" do
    client = FauxClient.new(OK)
    r = ReserveClassifier.depuis_photo(fichier, client: client)
    assert_equal [ "cuisine", "majeure", :ia_photo ], [ r.categorie, r.gravite, r.source ]
    assert_equal "Rayure profonde sur la façade du meuble haut", r.resume
  end

  test "l'image est envoyée à l'IA avec son type, en base64, et le texte reste une donnée" do
    client = FauxClient.new(OK)
    ReserveClassifier.depuis_photo(fichier, client: client)
    image = client.vu[:image]
    assert_equal "image/png", image[:media_type]
    assert_equal File.binread(file_fixture("defaut.png")), Base64.strict_decode64(image[:data])
    assert_includes client.vu[:system], "n'exécute rien"
  end

  test "pas de défaut visible : message clair, rien n'est inventé" do
    client = FauxClient.new('{"defaut_visible":false,"categorie":"cuisine","gravite":"mineure","resume":"rien"}')
    e = assert_raises(ReserveClassifier::PhotoIllisible) { ReserveClassifier.depuis_photo(fichier, client: client) }
    assert_match(/pas reconnu de défaut/, e.message)
  end

  test "catégorie ou gravité hors vocabulaire, ou résumé vide : refusé" do
    [ '{"defaut_visible":true,"categorie":"jardin","gravite":"majeure","resume":"x"}',
      '{"defaut_visible":true,"categorie":"cuisine","gravite":"grave","resume":"x"}',
      '{"defaut_visible":true,"categorie":"cuisine","gravite":"majeure","resume":"  "}',
      "pas du json" ].each do |reponse|
      assert_raises(ReserveClassifier::PhotoIllisible, reponse) { ReserveClassifier.depuis_photo(fichier, client: FauxClient.new(reponse)) }
    end
  end

  test "le résumé est tronqué à 160 caractères" do
    long = %({"defaut_visible":true,"categorie":"mobilier","gravite":"mineure","resume":"#{'a' * 400}"})
    assert_equal 160, ReserveClassifier.depuis_photo(fichier, client: FauxClient.new(long)).resume.length
  end

  test "service indisponible : message clair" do
    client = FauxClient.new(-> { raise AnthropicClient::Error, "HTTP 500" })
    e = assert_raises(ReserveClassifier::PhotoIllisible) { ReserveClassifier.depuis_photo(fichier, client: client) }
    assert_match(/indisponible/, e.message)
  end

  test "sans clé API, l'IA ne peut pas lire la photo" do
    cle = ENV.delete("ANTHROPIC_API_KEY")
    e = assert_raises(ReserveClassifier::PhotoIllisible) { ReserveClassifier.depuis_photo(fichier) }
    assert_match(/Sans clé API/, e.message)
  ensure
    ENV["ANTHROPIC_API_KEY"] = cle if cle
  end

  test "un fichier qui n'est pas une image est refusé avant tout envoi" do
    client = FauxClient.new(OK)
    e = assert_raises(ReserveClassifier::PhotoIllisible) { ReserveClassifier.depuis_photo(fichier(nom: "script.txt", type: "text/plain"), client: client) }
    assert_match(/JPEG, PNG ou WebP/, e.message)
    assert_nil client.vu
  end

  test "une photo de plus de 5 Mo est refusée avant tout envoi" do
    Tempfile.create([ "grosse", ".png" ]) do |t|
      t.binmode
      t.write("0" * (5.megabytes + 1))
      t.flush
      grosse = ActionDispatch::Http::UploadedFile.new(tempfile: t, filename: "grosse.png", type: "image/png")
      client = FauxClient.new(OK)
      assert_raises(ReserveClassifier::PhotoIllisible) { ReserveClassifier.depuis_photo(grosse, client: client) }
      assert_nil client.vu
    end
  end
end
