# frozen_string_literal: true

# Regional currency codes offered on gift forms (O3).
# Traceability: [REQ-ITEM-001]
class ItemCurrency
  SELECTOR = %w[CRC USD EUR MXN].freeze

  # [REQ-ITEM-001] Options for a select, preserving legacy out-of-list values.
  def self.options_for(current = nil)
    list = SELECTOR.dup
    normalized = current.to_s.strip.upcase
    list << normalized if normalized.match?(/\A[A-Z]{3}\z/) && !list.include?(normalized)
    list.first(8)
  end
end
