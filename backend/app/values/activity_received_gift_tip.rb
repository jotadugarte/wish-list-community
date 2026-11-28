# frozen_string_literal: true

# Read model: soft tip of received-gift titles (never gifter identity).
# Traceability: [REQ-ACT-006]
class ActivityReceivedGiftTip
  attr_reader :titles

  def initialize(titles)
    raise ArgumentError, "Pre-condition failed: titles required" if titles.nil?
    raise ArgumentError, "Pre-condition failed: titles must be ReceivedGiftTitle" unless titles.all? { |t| t.is_a?(ReceivedGiftTitle) }

    @titles = titles.freeze
  end

  def empty?
    titles.empty?
  end

  # [REQ-ACT-006] [O4A] JSON exposes titles only.
  def as_json(*)
    { "titles" => titles.map(&:value) }
  end
end
