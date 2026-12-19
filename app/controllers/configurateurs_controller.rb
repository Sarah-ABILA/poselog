class ConfigurateursController < ApplicationController
  before_action :charger_chantier

  def show
    @cfg = ConfigurationCuisine.new(config_params)
  end

  # Transforme la configuration en devis de pose (brouillon). Les prix viennent du catalogue.
  def devis
    cfg = ConfigurationCuisine.new(config_params)
    unless cfg.valid?
      return redirect_to chantier_configurateur_path(@chantier, cfg: config_params.to_h), alert: cfg.errors.full_messages.to_sentence
    end

    devis = Devis.transaction do
      nouveau = @chantier.devis.create!(objet: cfg.objet_devis, valide_jusqu_au: 30.days.from_now.to_date)
      cfg.lignes_devis.each { |code, quantite| nouveau.ajouter_prestation!(code, quantite) }
      nouveau
    end
    redirect_to devis_path(devis), notice: "Devis de pose créé depuis la configuration : relis les lignes avant de l'envoyer."
  end

  private

  def charger_chantier
    @chantier = Chantier.find(params[:chantier_id])
  end

  def config_params
    params.fetch(:cfg, {}).permit(:forme, :a, :b, :c, :evier, :lave_vaisselle, :plaque, :hotte, :credence, :depose)
  end
end
