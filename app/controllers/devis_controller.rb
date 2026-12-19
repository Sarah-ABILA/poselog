class DevisController < ApplicationController
  def new
    @chantier = Chantier.find(params[:chantier_id])
    @devis = @chantier.devis.new(valide_jusqu_au: 30.days.from_now.to_date)
  end

  def create
    @chantier = Chantier.find(params[:chantier_id])
    @devis = @chantier.devis.new(params.expect(devis: %i[objet valide_jusqu_au]))
    if @devis.save
      redirect_to devis_path(@devis), notice: "Devis créé : ajoute maintenant des lignes."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @devis = Devis.includes(:chantier, :lignes).find(params[:id])
  end

  def imprimer
    @devis = Devis.includes(:chantier, :lignes).find(params[:id])
    render layout: "pv"
  end

  def statut
    devis = Devis.find(params[:id])
    devis.passer_a!(params.expect(:statut))
    redirect_to devis_path(devis), notice: "Devis #{devis.statut_libelle.downcase}."
  rescue ArgumentError => e
    redirect_to devis_path(devis), alert: e.message
  end

  def suggerer
    devis = Devis.find(params[:id])
    return redirect_to(devis_path(devis), alert: "Ce devis n'est plus modifiable.") unless devis.brouillon?

    proposition = DevisSuggester.call(params.expect(:besoin))
    return redirect_to(devis_path(devis), alert: "Je n'ai reconnu aucune prestation du catalogue dans cette description.") if proposition.lignes.empty?

    Devis.transaction { proposition.lignes.each { |l| devis.ajouter_prestation!(l.code, l.quantite) } }
    origine = proposition.source == :ia ? "par l'IA" : "par mots-clés (IA indisponible)"
    redirect_to devis_path(devis), notice: "#{proposition.lignes.size} ligne(s) proposée(s) #{origine} : vérifie les quantités, puis retire ce qui ne va pas."
  end

  def destroy
    devis = Devis.find(params[:id])
    return redirect_to(devis_path(devis), alert: "Seul un brouillon peut être supprimé.") unless devis.brouillon?
    chantier = devis.chantier
    devis.destroy
    redirect_to chantier, notice: "Brouillon supprimé."
  end
end
