module ApplicationHelper
  # 123456 (centimes) -> "1 234,56 €"
  def euros(cents)
    number_to_currency(cents.to_i / 100.0, unit: "€", format: "%n %u", separator: ",", delimiter: " ", precision: 2)
  end

  def quantite_lisible(quantite)
    number_with_precision(quantite, precision: 2, strip_insignificant_zeros: true, separator: ",")
  end
end
