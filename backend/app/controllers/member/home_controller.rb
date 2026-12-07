# frozen_string_literal: true

module Member
  # Events home landing (Ñata mock) — wishlists with event_date + weekday strip.
  # Traceability: [REQ-ARCH-001], [REQ-WISH-007] O5A–O15A
  class HomeController < BaseController
    # [REQ-WISH-007] Renders the events-home feed for the selected calendar day.
    def show
      skip_authorization
      selected = EventsHomeSelectedDate.parse(params[:date])
      scoped = policy_scope(Wishlist)
      @feed = EventsHomeFeedQuery.call(viewer: current_user, on_date: selected, wishlists: scoped)
      raise "Post-condition failed: feed missing" unless @feed.is_a?(EventsHomeFeed)
    end
  end
end
