# frozen_string_literal: true

# Builds the events-home feed from visible wishlists with event_date (no Event AR).
# Traceability: [REQ-WISH-002], [REQ-WISH-007] O6A/O14A/FC1
class EventsHomeFeedQuery
  class << self
    # [REQ-WISH-007] Pre-condition: viewer is a persisted User.
    # Post-condition: returns EventsHomeFeed for the selected calendar day.
    # Pass +wishlists+ from the controller's +policy_scope(Wishlist)+ so Pundit
    # after-actions remain a tripwire (do not rely on a service-only scope).
    def call(viewer:, on_date: nil, wishlists: nil)
      raise ArgumentError, "Pre-condition failed: viewer required" unless viewer.is_a?(User) && viewer.persisted?

      selected = on_date.presence || Time.zone.today
      selected = Date.parse(selected.to_s) unless selected.is_a?(Date)
      strip = WeekdayStrip.for_date(selected)
      cards, truncated = load_cards(viewer: viewer, on_date: selected, wishlists: wishlists)
      feed = EventsHomeFeed.new(
        cards: cards,
        weekday_strip: strip,
        selected_date: selected,
        truncated: truncated
      )
      raise "Post-condition failed: selected_date mismatch" unless feed.selected_date == selected

      feed
    end

    private

    def load_cards(viewer:, on_date:, wishlists:)
      max = EventsHomeFeed::MAX_CARDS
      scope = (wishlists || Pundit.policy_scope!(viewer, Wishlist))
              .where.not(event_date: nil)
              .where(event_date: on_date)
              .order(:event_date, :id)
              .limit(max + 1)
      rows = scope.to_a
      truncated = rows.size > max
      cards = rows.first(max).map { |wishlist| EventCard.from_wishlist(wishlist, today: Time.zone.today) }
      [ cards, truncated ]
    end
  end
end
