# frozen_string_literal: true

# Closed pastel surface key for events-home cards (Ñata tokens).
# Traceability: [REQ-WISH-007]
class PastelKey
  ALLOWED = %w[cream rose lavender mint].freeze

  attr_reader :value

  # [REQ-WISH-007] Pre-condition: raw is one of ALLOWED (or coercible).
  # Post-condition: value is a frozen allowed key.
  def self.parse(raw)
    key = raw.to_s
    raise ArgumentError, "Pre-condition failed: unknown pastel key" unless ALLOWED.include?(key)

    vo = new(key)
    raise "Post-condition failed: blank pastel key" if vo.value.empty?

    vo
  end

  # [REQ-WISH-007] Stable cycle from wishlist id.
  def self.for_wishlist_id(wishlist_id)
    raise ArgumentError, "Pre-condition failed: wishlist_id required" if wishlist_id.blank?

    parse(ALLOWED[wishlist_id.to_i % ALLOWED.size])
  end

  def initialize(value)
    @value = value.freeze
  end

  def to_s
    value
  end

  def ==(other)
    other.is_a?(self.class) && other.value == value
  end
end
