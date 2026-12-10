# frozen_string_literal: true

# Value Object for an optional gift store / Tienda label folded into specifications.
# Traceability: [REQ-ITEM-006]
class StoreName
  MAX_LENGTH = 120

  attr_reader :value

  # [REQ-ITEM-006] Pre: raw non-blank, ≤ MAX_LENGTH, no control chars after strip.
  # Post: @value is a frozen non-blank string.
  def initialize(raw)
    normalized = raw.to_s.strip
    raise ArgumentError, "store_name cannot be blank" if normalized.empty?
    raise ArgumentError, "store_name too long" if normalized.length > MAX_LENGTH
    raise ArgumentError, "store_name has invalid characters" if normalized.match?(/[\x00-\x08\x0B\x0C\x0E-\x1F]/)

    @value = normalized.freeze
    raise "Post-condition failed: value must be frozen non-blank" unless @value.frozen? && !@value.empty?
  end

  # Returns nil for blank input; raises for overlong/invalid non-blank values.
  def self.try(raw)
    return nil if raw.nil? || raw.to_s.strip.empty?

    new(raw)
  end

  def ==(other)
    other.is_a?(self.class) && value == other.value
  end
  alias eql? ==

  def hash
    value.hash
  end

  def to_s
    value
  end
end
