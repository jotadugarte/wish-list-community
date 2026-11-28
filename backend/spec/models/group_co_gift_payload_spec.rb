# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GroupCoGift payloads [REQ-COGIFT-004]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:outsider) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 4, private_note: "secret") }

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
    Friendship.create!(requester: owner, addressee: outsider, status: "accepted")
  end

  it "shows roster to pool members and hides from owner/outsider [REQ-COGIFT-004] O3B" do
    pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver)
    m = GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: friend)
    GroupCoGiftService.accept!(membership: m, actor: friend)

    expect(pool.as_api_json(viewer: reserver)).to include(:memberships, :label_key)
    expect(pool.as_api_json(viewer: friend)).to include(:memberships)
    expect(pool.as_api_json(viewer: owner)).to be_nil
    expect(pool.as_api_json(viewer: outsider)).to be_nil

    json = reservation.as_api_json(viewer: friend)
    expect(json[:group_co_gift]).to be_present
    expect(json).not_to have_key(:private_note)

    reserver_json = reservation.as_api_json(viewer: reserver)
    expect(reserver_json[:private_note]).to eq("secret")

    expect(item.availability_for(outsider)).to eq("unavailable")
    expect(item.availability_for(friend)).to eq("shared_gift")
    expect(item.availability_for(reserver)).to eq("reserved_by_me")
    friend_item = item.as_api_json(viewer: friend)
    expect(friend_item[:group_co_gift_label_key]).to eq("group_co_gifting.label")
    expect(item.as_api_json(viewer: owner)).not_to have_key(:availability)
  end
end
