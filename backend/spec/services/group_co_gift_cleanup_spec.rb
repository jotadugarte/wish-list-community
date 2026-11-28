# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGiftService, "cleanup [REQ-COGIFT-003]" do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) do
    create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5)
  end

  def befriend!(a, b)
    Friendship.create!(requester: a, addressee: b, status: "accepted")
  end

  let!(:pool) do
    befriend!(owner, reserver)
    befriend!(owner, friend)
    befriend!(reserver, friend)
    described_class.create_pool!(reservation: reservation, actor: reserver)
  end
  let!(:membership) do
    m = described_class.invite!(pool: pool, actor: reserver, invitee: friend)
    described_class.accept!(membership: m, actor: friend)
    m
  end

  it "allows member leave without canceling reservation [REQ-COGIFT-003] O5A" do
    described_class.leave!(pool: pool, actor: friend)
    expect(membership.reload.status).to eq("left")
    expect(reservation.reload.status).to eq("active")
    expect(pool.reload.status).to eq("open")
  end

  it "allows reserver to remove a member [REQ-COGIFT-003] O5A" do
    described_class.remove!(pool: pool, actor: reserver, member: friend)
    expect(membership.reload.status).to eq("removed")
  end

  it "removes membership on Block Wins between reserver and member [REQ-COGIFT-003] [REQ-BLOCK-001]" do
    UserBlock.block!(blocker: reserver, blocked: friend)
    expect(membership.reload.status).to eq("removed")
    expect(pool.reload.status).to eq("open")
  end

  it "dissolves pool when Block Wins between reserver and owner [REQ-COGIFT-003] O5A" do
    UserBlock.block!(blocker: reserver, blocked: owner)
    expect(pool.reload.status).to eq("dissolved")
    expect(reservation.reload.status).to eq("canceled")
  end

  it "dissolves pool when reservation is canceled [REQ-COGIFT-003]" do
    ReservationService.cancel!(reservation: reservation, actor: reserver)
    expect(pool.reload.status).to eq("dissolved")
  end

  it "dissolves pool on auto_release [REQ-COGIFT-003]" do
    reservation.update_columns(status: "expired_grace", grace_expires_at: 1.hour.ago)
    ReservationGraceSweepJob.perform_now
    expect(reservation.reload.status).to eq("auto_released")
    expect(pool.reload.status).to eq("dissolved")
  end

  it "removes membership on unfriend between reserver and member [REQ-COGIFT-003] O5A" do
    friendship = Friendship.find_by(requester: reserver, addressee: friend) ||
                 Friendship.find_by!(requester: friend, addressee: reserver)
    friendship.remove!(actor: reserver)
    expect(membership.reload.status).to eq("removed")
    expect(pool.reload.status).to eq("open")
  end

  it "dissolves pool when item soft-delete cancels holds [REQ-COGIFT-003]" do
    Reservation.cancel_active_holds_for_item!(item.id)
    expect(reservation.reload.status).to eq("canceled")
    expect(pool.reload.status).to eq("dissolved")
  end

  it "dissolves pool when reserver account cancel_for_reserver! runs [REQ-COGIFT-003]" do
    Reservation.cancel_for_reserver!(reserver.id)
    expect(reservation.reload.status).to eq("canceled")
    expect(pool.reload.status).to eq("dissolved")
  end
end
