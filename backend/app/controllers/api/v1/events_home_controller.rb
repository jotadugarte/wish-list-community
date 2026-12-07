# frozen_string_literal: true

module Api
  module V1
    # Events-home feed for Flutter parity with Hotwire (O5A/O6A/O14A).
    # Traceability: [REQ-ARCH-001], [REQ-WISH-007]
    class EventsHomeController < BaseController
      # [REQ-WISH-007] Returns weekday strip + EventCard JSON for the selected day.
      def show
        skip_authorization
        selected = EventsHomeSelectedDate.parse(params[:date])
        scoped = policy_scope(Wishlist)
        feed = EventsHomeFeedQuery.call(viewer: current_user, on_date: selected, wishlists: scoped)
        render json: serialize_feed(feed), status: :ok
      end

      private

      def serialize_feed(feed)
        {
          selected_date: feed.selected_date.iso8601,
          empty: feed.empty?,
          truncated: feed.truncated?,
          weekday_strip: {
            dates: feed.weekday_strip.dates.map(&:iso8601),
            labels_es: feed.weekday_strip.labels_es,
            labels_en: feed.weekday_strip.labels_en
          },
          cards: feed.cards.map { |card| serialize_card(card) },
          featured_cards: feed.featured_cards.map { |card| serialize_card(card) },
          upcoming_cards: feed.upcoming_cards.map { |card| serialize_card(card) }
        }
      end

      def serialize_card(card)
        {
          wishlist_id: card.wishlist_id,
          title: card.title,
          event_date: card.event_date.iso8601,
          days_until: card.days_until,
          pastel_key: card.pastel_key.value
        }
      end
    end
  end
end
