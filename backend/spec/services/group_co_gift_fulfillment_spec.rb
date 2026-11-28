# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GroupCoGift fulfillment [REQ-COGIFT-005]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist, title: "Laptop") }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5) }

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
  end

  it "only reserver marks purchased; thank-you fans out to accepted members [REQ-COGIFT-005] O4A O7B" do
    pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver)
    m = GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: friend)
    GroupCoGiftService.accept!(membership: m, actor: friend)

    expect {
      GiftService.mark_purchased!(reservation: reservation, actor: friend)
    }.to raise_error(GiftService::Error)

    gift = GiftService.mark_purchased!(reservation: reservation, actor: reserver)
    GiftService.mark_delivered!(gift: gift, actor: reserver)
    GiftService.confirm_received!(gift: gift, actor: owner, thank_you_note: "Gracias equipo")

    thank_you_events = Notification.where(event_key: "group_co_gift.thank_you")
    expect(thank_you_events.where(user_id: friend.id).count).to eq(1)
    expect(thank_you_events.where(user_id: owner.id).count).to eq(0)
    expect(pool.reload.status).to eq("dissolved")
  end
end
