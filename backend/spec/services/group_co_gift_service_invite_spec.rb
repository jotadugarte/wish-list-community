# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftService, "invite flows [REQ-COGIFT-002]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:stranger) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) do
    create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5)
  end

  def befriend!(a, b)
    Friendship.create!(requester: a, addressee: b, status: "accepted")
  end

  before do
    befriend!(reserver, friend)
    befriend!(owner, reserver)
    befriend!(owner, friend)
  end

  describe ".create_pool! [REQ-COGIFT-002] [REQ-COGIFT-001]" do
    it "creates an open pool for the reservation owner [REQ-COGIFT-002]" do
      pool = described_class.create_pool!(reservation: reservation, actor: reserver)
      expect(pool).to be_persisted
      expect(pool.status).to eq("open")
    end

    it "rejects non-reserver [REQ-COGIFT-002]" do
      expect {
        described_class.create_pool!(reservation: reservation, actor: friend)
      }.to raise_error(GroupCoGiftService::Error)
    end

    it "rejects when reservation is purchased_secret completed path not active hold [REQ-COGIFT-002] FC1B" do
      reservation.update_columns(status: "completed_by_gift")
      expect {
        described_class.create_pool!(reservation: reservation, actor: reserver)
      }.to raise_error(GroupCoGiftService::Error)
    end

    it "allows create while expired_grace [REQ-COGIFT-002] FC1B" do
      reservation.update_columns(status: "expired_grace", grace_expires_at: 2.days.from_now)
      pool = described_class.create_pool!(reservation: reservation, actor: reserver)
      expect(pool.status).to eq("open")
    end
  end

  describe ".invite! [REQ-COGIFT-002] O2" do
    let!(:pool) { described_class.create_pool!(reservation: reservation, actor: reserver) }

    it "reserver invites a friend with list access [REQ-COGIFT-002]" do
      membership = described_class.invite!(pool: pool, actor: reserver, invitee: friend)
      expect(membership.status).to eq("pending")
      expect(membership.user_id).to eq(friend.id)
    end

    it "rejects stranger without list access [REQ-COGIFT-002]" do
      expect {
        described_class.invite!(pool: pool, actor: reserver, invitee: stranger)
      }.to raise_error(GroupCoGiftService::Error)
    end

    it "authorized member can invite after can_invite [REQ-COGIFT-002] O2 hybrid" do
      membership = described_class.invite!(pool: pool, actor: reserver, invitee: friend)
      described_class.accept!(membership: membership, actor: friend)
      described_class.authorize_invite!(pool: pool, actor: reserver, member: friend, can_invite: true)

      other = create(:user)
      befriend!(owner, other)
      befriend!(friend, other)
      befriend!(reserver, other)

      invited = described_class.invite!(pool: pool, actor: friend, invitee: other)
      expect(invited.status).to eq("pending")
    end

    it "rejects invite when reservation no longer active/grace [REQ-COGIFT-002] FC1B" do
      reservation.update_columns(status: "canceled")
      expect {
        described_class.invite!(pool: pool, actor: reserver, invitee: friend)
      }.to raise_error(GroupCoGiftService::Error)
    end
  end

  describe ".accept! / .decline! / .authorize_invite! [REQ-COGIFT-002]" do
    let!(:pool) { described_class.create_pool!(reservation: reservation, actor: reserver) }
    let!(:membership) { described_class.invite!(pool: pool, actor: reserver, invitee: friend) }

    it "accepts a pending invite [REQ-COGIFT-002]" do
      described_class.accept!(membership: membership, actor: friend)
      expect(membership.reload.status).to eq("accepted")
    end

    it "declines a pending invite [REQ-COGIFT-002]" do
      described_class.decline!(membership: membership, actor: friend)
      expect(membership.reload.status).to eq("declined")
    end

    it "only reserver authorizes can_invite [REQ-COGIFT-002]" do
      described_class.accept!(membership: membership, actor: friend)
      expect {
        described_class.authorize_invite!(pool: pool, actor: friend, member: friend, can_invite: true)
      }.to raise_error(GroupCoGiftService::Error)
    end
  end
end
