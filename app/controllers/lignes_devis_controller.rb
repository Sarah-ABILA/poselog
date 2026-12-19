class LignesDevisController < ApplicationController
  def create
    @devis = Devis.find(params[:devis_id])
    attributs = params.expect(ligne: %i[prestation quantite designation unite prix_euros tva_taux])
    if attributs[:prestation].present?
      @devis.ajouter_prestation!(attributs[:prestation], decimal(attributs[:quantite]))
    else
      @devis.lignes.create!(designation: attributs[:designation], quantite: decimal(attributs[:quantite]),
                            unite: attributs[:unite].presence || "u",
                            prix_unitaire_cents: (decimal(attributs[:prix_euros]) * 100).round,
                            tva_taux: decimal(attributs[:tva_taux].presence || 10))
    end
    redirect_to devis_path(@devis), notice: "Ligne ajoutée."
  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    redirect_to devis_path(@devis), alert: e.message.delete_prefix("Validation failed: ")
  end

  def destroy
    ligne = LigneDevis.find(params[:id])
    devis = ligne.devis
    if ligne.destroy
      redirect_to devis_path(devis), notice: "Ligne supprimée."
    else
      redirect_to devis_path(devis), alert: ligne.errors.full_messages.to_sentence
    end
  end

  private

  # "3,5" ou "3.5" -> BigDecimal ; texte invalide -> 0 (refusé ensuite par la validation).
  def decimal(valeur)
    BigDecimal(valeur.to_s.strip.tr(",", "."), exception: false) || 0
  end
end
