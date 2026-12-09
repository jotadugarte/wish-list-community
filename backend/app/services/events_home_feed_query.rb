# frozen_string_literal: true

# Builds the events-home feed from visible wishlists with event_date (no Event AR).
# Traceability: [REQ-WISH-002], [REQ-WISH-007] O6A/O14A/FC1
class EventsHomeFeedQuery
  class << self
    # [REQ-WISH-007] Pre-condition: viewer is a persisted User.
    # Post-condition: returns EventsHomeFeed with today's week strip (decorative)
    # and upcoming event cards independent of weekday taps.
    # Pass +wishlists+ from the controller's +policy_scope(Wishlist)+ so Pundit
    # after-actions remain a tripwire (do not rely on a service-only scope).
    # +on_date+ is ignored for filtering (kept for call-site compatibility).
    def call(viewer:, on_date: nil, wishlists: nil)
      raise ArgumentError, "Pre-condition failed: viewer required" unless viewer.is_a?(User) && viewer.persisted?

      today = Time.zone.today
      strip = WeekdayStrip.for_date(today)
      cards, truncated = load_cards(viewer: viewer, wishlists: wishlists)
      feed = EventsHomeFeed.new(
        cards: cards,
        weekday_strip: strip,
        selected_date: today,
        truncated: truncated
      )
      raise "Post-condition failed: selected_date must be today" unless feed.selected_date == today

      feed
    end

    private

    def load_cards(viewer:, wishlists:)
      max = EventsHomeFeed::MAX_CARDS
      today = Time.zone.today
      scope = (wishlists || Pundit.policy_scope!(viewer, Wishlist))
              .where.not(event_date: nil)
              .where("event_date >= ?", today)
              .order(:event_date, :id)
              .limit(max + 1)
      rows = scope.to_a
      truncated = rows.size > max
      cards = rows.first(max).map { |wishlist| EventCard.from_wishlist(wishlist, today: today) }
      [ cards, truncated ]
    end
  end
end
