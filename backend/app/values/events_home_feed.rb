# frozen_string_literal: true

# Events home feed: decorative weekday strip (today) + upcoming EventCards.
# Traceability: [REQ-WISH-007] O5A/O6A/O14A
class EventsHomeFeed
  MAX_CARDS = 100
  FEATURED_LIMIT = 2

  attr_reader :cards, :weekday_strip, :selected_date, :truncated

  # [REQ-WISH-007] Pre-condition: cards enumerable of EventCard; strip present.
  # Post-condition: card count bounded.
  def initialize(cards:, weekday_strip:, selected_date:, truncated: false)
    raise ArgumentError, "Pre-condition failed: weekday_strip required" unless weekday_strip.is_a?(WeekdayStrip)
    raise ArgumentError, "Pre-condition failed: selected_date required" unless selected_date.is_a?(Date)

    @cards = Array(cards).freeze
    @weekday_strip = weekday_strip
    @selected_date = selected_date
    @truncated = truncated == true
    raise "Post-condition failed: too many cards" if @cards.size > MAX_CARDS
  end

  def empty?
    cards.empty?
  end

  def truncated?
    truncated
  end

  # [REQ-WISH-007] O6A/FC5 — up to two featured cards (event_date asc + id already applied).
  def featured_cards
    cards.first(FEATURED_LIMIT)
  end

  # [REQ-WISH-007] O6A — remaining cards for the horizontal Próximos row.
  def upcoming_cards
    cards.drop(FEATURED_LIMIT)
  end
end
