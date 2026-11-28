# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftNotifier, "[REQ-COGIFT-006]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:member) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 4) }

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: member, status: "accepted")
    Friendship.create!(requester: reserver, addressee: member, status: "accepted")
  end

  it "exposes the full co-gift catalog keys [REQ-COGIFT-006] O6A" do
    expect(described_class::EVENT_KEYS).to match_array(%w[
      group_co_gift.invited
      group_co_gift.accepted
      group_co_gift.declined
      group_co_gift.joined
      group_co_gift.left
      group_co_gift.removed
      group_co_gift.extended
      group_co_gift.canceled
      group_co_gift.purchased
      group_co_gift.delivered
      group_co_gift.received
      group_co_gift.grace_started
      group_co_gift.auto_released
      group_co_gift.thank_you
    ])
    expect(described_class::EVENT_KEYS).to all(be_in(NotificationPreference::DEFAULT_EVENTS))
  end

  it "never notifies the wishlist owner/recipient [REQ-COGIFT-006] O6A" do
    pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver)
    m = GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: member)
    GroupCoGiftService.accept!(membership: m, actor: member)
    Notification.delete_all

    expect {
      described_class.notify!(
        users: [ owner, member ],
        event_key: "group_co_gift.left",
        title: "left",
        exclude_user_ids: [ owner.id ]
      )
    }.to change(Notification, :count).by(1)

    expect(Notification.where(user_id: owner.id).count).to eq(0)
    expect(Notification.where(user_id: member.id).count).to eq(1)
  end
end
