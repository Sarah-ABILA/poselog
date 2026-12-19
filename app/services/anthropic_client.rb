require "net/http"
require "json"

# Client minimal pour l'API Messages d'Anthropic.
# La clé vient uniquement de ENV["ANTHROPIC_API_KEY"] (jamais du code ni du dépôt).
class AnthropicClient
  class Error < StandardError; end

  ENDPOINT = URI("https://api.anthropic.com/v1/messages").freeze
  API_VERSION = "2023-06-01".freeze
  DEFAULT_MODEL = "claude-haiku-5-5".freeze

  def self.configured?
    ENV["ANTHROPIC_API_KEY"].present?
  end

  def initialize(api_key: ENV["ANTHROPIC_API_KEY"], model: ENV.fetch("ANTHROPIC_MODEL", DEFAULT_MODEL))
    @api_key = api_key
    @model = model
  end

  # Renvoie le texte de la première réponse du modèle.
  # image : { media_type: "image/jpeg", data: "<base64>" } (facultatif).
  def message(system:, user:, max_tokens: 1200, image: nil)
    raise Error, "Clé API manquante" if @api_key.blank?

    http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
    http.use_ssl = true
    http.open_timeout = 5
    http.read_timeout = 30

    request = Net::HTTP::Post.new(ENDPOINT)
    request["content-type"] = "application/json"
    request["x-api-key"] = @api_key
    request["anthropic-version"] = API_VERSION
    request.body = {
      model: @model,
      max_tokens: max_tokens,
      system: system,
      messages: [ { role: "user", content: contenu(user, image) } ]
    }.to_json

    response = http.request(request)
    # On ne journalise que le code HTTP, jamais le contenu des échanges.
    raise Error, "Réponse HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body).dig("content", 0, "text").to_s
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, JSON::ParserError, SystemCallError => e
    raise Error, e.class.name
  end

  private

  def contenu(texte, image)
    return texte unless image
    [ { type: "image", source: { type: "base64", media_type: image.fetch(:media_type), data: image.fetch(:data) } },
      { type: "text", text: texte } ]
  end
end
