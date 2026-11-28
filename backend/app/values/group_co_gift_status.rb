# frozen_string_literal: true

# Value Object for group co-gifting pool lifecycle.
# Traceability: [REQ-COGIFT-001]
class GroupCoGiftStatus
  ALLOWED = %w[open dissolved].freeze
  OPEN = "open"
  DISSOLVED = "dissolved"

  attr_reader :value

  # [REQ-COGIFT-001] Pre-condition: raw normalizes to an allowed pool status.
  # Post-condition: @value is a frozen allowed status string.
  def initialize(raw_status)
    normalized = raw_status.to_s.strip.downcase
    raise ArgumentError, "Invalid group co-gift status: #{raw_status}" unless ALLOWED.include?(normalized)

    @value = normalized.freeze
    raise "Post-condition failed: status must be frozen allowed value" unless @value.frozen? && ALLOWED.include?(@value)
  end

  def open?
    value == OPEN
  end

  def dissolved?
    value == DISSOLVED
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
