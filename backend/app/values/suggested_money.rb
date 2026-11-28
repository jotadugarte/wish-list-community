# frozen_string_literal: true

# Best-effort money pair from a store preview (may omit currency).
# Traceability: [REQ-ITEM-006]
class SuggestedMoney
  ISO_CURRENCY = /\A[A-Z]{3}\z/

  attr_reader :cents, :currency

  # [REQ-ITEM-006] Pre: raw_amount present string/number. Post: cents Integer >= 0 or nil.
  def self.parse(raw_amount:, raw_currency: nil)
    cents = amount_to_cents(raw_amount)
    return new(cents: nil, currency: nil) if cents.nil?

    currency = normalize_currency(raw_currency)
    new(cents: cents, currency: currency)
  end

  def self.amount_to_cents(raw)
    text = raw.to_s.strip.gsub(/[,\s]/, "")
    return nil if text.empty?
    return nil unless text.match?(/\A\d+(\.\d{1,2})?\z/)

    dollars, frac = text.split(".", 2)
    frac_digits = (frac || "").ljust(2, "0")[0, 2]
    (dollars.to_i * 100) + frac_digits.to_i
  end
  private_class_method :amount_to_cents

  def self.normalize_currency(raw)
    code = raw.to_s.strip.upcase
    return nil unless code.match?(ISO_CURRENCY)

    code
  end
  private_class_method :normalize_currency

  def initialize(cents:, currency:)
    @cents = cents
    @currency = currency
  end

  def blank?
    cents.nil?
  end
end
