class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  before_action :authentifier

  private

  # Accès protégé par un mot de passe unique (variable POSELOG_PASSWORD).
  # En production, sans mot de passe configuré, personne n'entre.
  def authentifier
    attendu = ENV["POSELOG_PASSWORD"].to_s
    if attendu.empty?
      return if Rails.env.development? || Rails.env.test?
      head :service_unavailable
      return
    end
    authenticate_or_request_with_http_basic("Poselog") do |_utilisateur, mot_de_passe|
      ActiveSupport::SecurityUtils.secure_compare(mot_de_passe.to_s, attendu)
    end
  end
end
