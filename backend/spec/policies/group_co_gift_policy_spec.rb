# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftPolicy, "[REQ-COGIFT-002]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:stranger) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 4) }
  let(:pool) { GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver) }
  let(:membership) do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
    m = GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: friend)
    GroupCoGiftService.accept!(membership: m, actor: friend)
    m
  end

  before { membership }

  it "allows invite only for reserver or can_invite members [REQ-COGIFT-002] O2" do
    expect(described_class.new(reserver, pool).invite?).to eq(true)
    expect(described_class.new(friend, pool).invite?).to eq(false)
    GroupCoGiftService.authorize_invite!(pool: pool, actor: reserver, member: friend, can_invite: true)
    expect(described_class.new(friend, pool).invite?).to eq(true)
    expect(described_class.new(stranger, pool).invite?).to eq(false)
  end

  it "allows leave only for accepted non-reserver members [REQ-COGIFT-003] O5A" do
    expect(described_class.new(friend, pool).leave?).to eq(true)
    expect(described_class.new(reserver, pool).leave?).to eq(false)
    expect(described_class.new(stranger, pool).leave?).to eq(false)
  end
end

RSpec.describe GroupCoGiftMembershipPolicy, "[REQ-COGIFT-002]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:stranger) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 4) }

  let(:membership) do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
    pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver)
    GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: friend)
  end

  it "allows accept/decline only for the invitee [REQ-COGIFT-002]" do
    expect(described_class.new(friend, membership).accept?).to eq(true)
    expect(described_class.new(friend, membership).decline?).to eq(true)
    expect(described_class.new(reserver, membership).accept?).to eq(false)
    expect(described_class.new(stranger, membership).accept?).to eq(false)
  end
end
