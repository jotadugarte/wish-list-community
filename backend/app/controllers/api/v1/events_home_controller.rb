# frozen_string_literal: true

module Api
  module V1
    # Events-home feed for Flutter parity with Hotwire (O5A/O6A/O14A).
    # Traceability: [REQ-ARCH-001], [REQ-WISH-004]
    class EventsHomeController < BaseController
      # [REQ-WISH-004] Returns weekday strip + EventCard JSON for the selected day.
      def show
        skip_authorization
        skip_policy_scope
        selected = parse_selected_date(params[:date])
        feed = EventsHomeFeedQuery.call(viewer: current_user, on_date: selected)
        render json: serialize_feed(feed), status: :ok
      end

      private

      def parse_selected_date(raw)
        return Time.zone.today if raw.blank?

        Date.iso8601(raw.to_s)
      rescue ArgumentError
        Time.zone.today
      end

      def serialize_feed(feed)
        {
          selected_date: feed.selected_date.iso8601,
          empty: feed.empty?,
          weekday_strip: {
            dates: feed.weekday_strip.dates.map(&:iso8601),
            labels_es: feed.weekday_strip.labels_es,
            labels_en: feed.weekday_strip.labels_en
          },
          cards: feed.cards.map do |card|
            {
              wishlist_id: card.wishlist_id,
              title: card.title,
              event_date: card.event_date.iso8601,
              days_until: card.days_until,
              pastel_key: card.pastel_key
            }
          end
        }
      end
    end
  end
end
