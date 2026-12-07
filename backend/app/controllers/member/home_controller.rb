# frozen_string_literal: true

module Member
  # Events home landing (Ñata mock) — wishlists with event_date + weekday strip.
  # Traceability: [REQ-ARCH-001], [REQ-WISH-004] O5A–O15A
  class HomeController < BaseController
    # [REQ-WISH-004] Renders the events-home feed for the selected calendar day.
    def show
      skip_authorization
      selected = parse_selected_date(params[:date])
      @feed = EventsHomeFeedQuery.call(viewer: current_user, on_date: selected)
      raise "Post-condition failed: feed missing" unless @feed.is_a?(EventsHomeFeed)
    end

    private

    def parse_selected_date(raw)
      return Time.zone.today if raw.blank?

      Date.iso8601(raw.to_s)
    rescue ArgumentError
      Time.zone.today
    end
  end
end
