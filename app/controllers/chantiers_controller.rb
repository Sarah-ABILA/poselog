class ChantiersController < ApplicationController
  def index
    @chantiers = Chantier.includes(:logements).order(:nom)
  end

  def show
    @chantier = Chantier.find(params[:id])
    @logements = @chantier.logements.includes(:taches, :reserves).order(:reference)
  end

  def new
    @chantier = Chantier.new(type_ouvrage: "residence_etudiante")
  end

  def create
    @chantier = Chantier.new(chantier_params)
    if @chantier.save
      redirect_to @chantier, notice: "Chantier créé."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    Chantier.find(params[:id]).destroy
    redirect_to chantiers_path, notice: "Chantier supprimé."
  end

  private

  def chantier_params
    params.expect(chantier: %i[nom client adresse type_ouvrage date_debut date_fin_prevue])
  end
end
