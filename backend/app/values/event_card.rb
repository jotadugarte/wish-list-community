# frozen_string_literal: true

# UI value object for one events-home card (wishlist with event_date).
# Traceability: [REQ-WISH-007] O6A
class EventCard
  MAX_TITLE = 120

  attr_reader :wishlist_id, :title, :event_date, :pastel_key, :days_until

  # [REQ-WISH-007] Pre-condition: wishlist kept with event_date.
  # Post-condition: card exposes openable wishlist id + non-blank title.
  def self.from_wishlist(wishlist, today:)
    raise ArgumentError, "Pre-condition failed: wishlist required" unless wishlist.is_a?(Wishlist)
    raise ArgumentError, "Pre-condition failed: event_date required" if wishlist.event_date.blank?
    raise ArgumentError, "Pre-condition failed: today required" unless today.is_a?(Date)

    card = new(
      wishlist_id: wishlist.id,
      title: wishlist.title.to_s.strip,
      event_date: wishlist.event_date,
      pastel_key: PastelKey.for_wishlist_id(wishlist.id),
      days_until: (wishlist.event_date - today).to_i
    )
    raise "Post-condition failed: blank title" if card.title.empty?
    raise "Post-condition failed: missing wishlist id" if card.wishlist_id.blank?

    card
  end

  def initialize(wishlist_id:, title:, event_date:, pastel_key:, days_until:)
    key = pastel_key.is_a?(PastelKey) ? pastel_key : PastelKey.parse(pastel_key)
    @wishlist_id = wishlist_id
    @title = title.to_s[0, MAX_TITLE]
    @event_date = event_date
    @pastel_key = key
    @days_until = days_until
  end

  def pastel_key_value
    pastel_key.value
  end
end
