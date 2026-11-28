# frozen_string_literal: true

# Display title for a prior activity-scoped received gift (tip payload).
# Traceability: [REQ-ACT-006]
class ReceivedGiftTitle
  # Matches practical Item title storage width; tip truncates before wrap.
  MAX_LENGTH = 255

  attr_reader :value

  def initialize(raw)
    text = raw.to_s.strip
    raise ArgumentError, "Pre-condition failed: title required" if text.empty?
    raise ArgumentError, "Pre-condition failed: title too long" if text.length > MAX_LENGTH

    @value = text.freeze
  end

  def ==(other)
    other.is_a?(self.class) && other.value == value
  end
end
