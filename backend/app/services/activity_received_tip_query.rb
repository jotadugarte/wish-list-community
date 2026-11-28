# frozen_string_literal: true

# Loads activity-scoped received-gift titles for the soft tip when opening a peer list.
# Traceability: [REQ-ACT-006]
class ActivityReceivedTipQuery
  TITLE_CAP = 10
  MAX_SCAN = 50

  class << self
    # [REQ-ACT-006] Returns ActivityReceivedGiftTip or nil when tip must be omitted.
    def call(viewer:, owner_wishlist:)
      raise ArgumentError, "Pre-condition failed: viewer required" if viewer.nil?
      raise ArgumentError, "Pre-condition failed: owner_wishlist required" if owner_wishlist.nil?
      return nil unless owner_wishlist.activity_scoped?
      # [REQ-ACT-006] Tip is for peers opening the list — omit for the owner.
      return nil if viewer.id == owner_wishlist.owner_id
      return nil unless ActivityVisibilityGate.can_view_list?(viewer: viewer, owner_wishlist: owner_wishlist)
      return nil if target_opted_out?(owner_wishlist)

      titles = load_titles(owner_id: owner_wishlist.owner_id)
      return nil if titles.empty?

      tip = ActivityReceivedGiftTip.new(titles)
      raise "Post-condition failed: tip must not expose gifter keys" if tip.as_json.key?("gifter_id")
      tip
    end

    private

    def target_opted_out?(owner_wishlist)
      activity = owner_wishlist.activity
      return true if activity.nil?

      participant = activity.participants.find_by(user_id: owner_wishlist.owner_id, status: "accepted")
      return true if participant.nil?

      participant.hide_received_gift_tip == true
    end

    def load_titles(owner_id:)
      rows = GiftRecord
             .joins(item: :wishlist)
             .where(status: "received_confirmed")
             .where(wishlists: { owner_id: owner_id })
             .where.not(wishlists: { activity_id: nil })
             .order(Arel.sql("gift_records.updated_at DESC, gift_records.id DESC"))
             .limit(TITLE_CAP)
             .pluck("items.title")

      raise "Post-condition failed: title scan exceeded cap" if rows.size > TITLE_CAP

      rows.filter_map do |title|
        text = title.to_s.strip
        next if text.empty?

        # Truncate to VO max so long Item titles never crash tip load (FC3/FC4).
        text = text[0, ReceivedGiftTitle::MAX_LENGTH]
        ReceivedGiftTitle.new(text)
      end.first(TITLE_CAP)
    end
  end
end
