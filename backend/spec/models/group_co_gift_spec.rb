# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupCoGift do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner) }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) do
    create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5)
  end

  def create_pool!(res: reservation)
    described_class.create!(reservation: res, status: "open")
  end

  describe "core model [REQ-COGIFT-001]" do
    it "creates an open pool for a personal reservation [REQ-COGIFT-001]" do
      pool = create_pool!
      expect(pool).to be_persisted
      expect(pool.status).to eq("open")
      expect(pool.reservation_id).to eq(reservation.id)
      expect(described_class::MAX_ACCEPTED_MEMBERS).to eq(10)
      expect(described_class.name).not_to match(/cooperacha/i)
    end

    it "allows only one open pool per reservation [REQ-COGIFT-001]" do
      create_pool!
      expect {
        described_class.create!(reservation: reservation, status: "open")
      }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "refuses pools on activity-scoped wishlist reservations [REQ-COGIFT-001]" do
      activity = create(:activity, creator: owner)
      participant = create(:user)
      activity_list = create(:wishlist, owner: participant, activity_id: activity.id)
      activity_item = create(:item, wishlist: activity_list)
      other = create(:user)
      activity_res = create(
        :reservation,
        item: activity_item,
        user: other,
        status: "active",
        estimated_date: Date.current + 3
      )

      expect {
        described_class.create!(reservation: activity_res, status: "open")
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe "memberships [REQ-COGIFT-001]" do
    let(:pool) { create_pool! }
    let(:friend) { create(:user) }

    it "tracks membership statuses and can_invite [REQ-COGIFT-001]" do
      membership = pool.memberships.create!(user: friend, status: "pending", can_invite: false)
      expect(membership.status_vo.value).to eq("pending")
      expect(membership.can_invite).to be(false)
      membership.update!(status: "accepted", can_invite: true)
      expect(pool.accepted_memberships.count).to eq(1)
    end

    it "enforces soft max of 10 accepted members [REQ-COGIFT-001]" do
      described_class::MAX_ACCEPTED_MEMBERS.times do
        pool.memberships.create!(user: create(:user), status: "accepted", can_invite: false)
      end
      expect {
        pool.memberships.create!(user: create(:user), status: "accepted", can_invite: false)
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
