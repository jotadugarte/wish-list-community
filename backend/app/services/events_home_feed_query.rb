# frozen_string_literal: true

# Builds the events-home feed from visible wishlists with event_date (no Event AR).
# Traceability: [REQ-WISH-002], [REQ-WISH-004] O6A/O14A/FC1
class EventsHomeFeedQuery
  MAX_SCAN = 500

  class << self
    # [REQ-WISH-004] Pre-condition: viewer is a persisted User.
    # Post-condition: returns EventsHomeFeed for the selected calendar day.
    def call(viewer:, on_date: nil)
      raise ArgumentError, "Pre-condition failed: viewer required" unless viewer.is_a?(User) && viewer.persisted?

      selected = on_date.presence || Time.zone.today
      selected = Date.parse(selected.to_s) unless selected.is_a?(Date)
      strip = WeekdayStrip.for_date(selected)
      cards = load_cards(viewer: viewer, on_date: selected)
      feed = EventsHomeFeed.new(cards: cards, weekday_strip: strip, selected_date: selected)
      raise "Post-condition failed: selected_date mismatch" unless feed.selected_date == selected

      feed
    end

    private

    def load_cards(viewer:, on_date:)
      scope = Pundit.policy_scope!(viewer, Wishlist)
                   .where.not(event_date: nil)
                   .where(event_date: on_date)
                   .order(:event_date, :id)
                   .limit(MAX_SCAN)
      scope.map { |wishlist| EventCard.from_wishlist(wishlist, today: Time.zone.today) }
    end
  end
end
