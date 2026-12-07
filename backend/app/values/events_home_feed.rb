# frozen_string_literal: true

# Events home feed: weekday strip + EventCard list for one viewer day.
# Traceability: [REQ-WISH-004] O5A/O6A/O14A
class EventsHomeFeed
  MAX_CARDS = 100

  attr_reader :cards, :weekday_strip, :selected_date

  # [REQ-WISH-004] Pre-condition: cards enumerable of EventCard; strip present.
  # Post-condition: card count bounded.
  def initialize(cards:, weekday_strip:, selected_date:)
    raise ArgumentError, "Pre-condition failed: weekday_strip required" unless weekday_strip.is_a?(WeekdayStrip)
    raise ArgumentError, "Pre-condition failed: selected_date required" unless selected_date.is_a?(Date)

    @cards = Array(cards).first(MAX_CARDS).freeze
    @weekday_strip = weekday_strip
    @selected_date = selected_date
    raise "Post-condition failed: too many cards" if @cards.size > MAX_CARDS
  end

  def empty?
    cards.empty?
  end
end
