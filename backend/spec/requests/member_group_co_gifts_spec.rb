# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Member GroupCoGifts Hotwire [REQ-COGIFT-004]", type: :request do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5) }

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    post "/session", params: { email_address: reserver.email_address, password: "SecurePassword123!" }
  end

  it "creates a pool from My Reservations [REQ-COGIFT-002]" do
    post member_reservation_group_co_gifts_path(reservation)
    expect(response).to redirect_to(member_reservations_path)
    expect(GroupCoGift.open_pools.find_by(reservation_id: reservation.id)).to be_present

    get member_reservations_path
    expect(response.body).to match(/Regalo en Equipo|Co-Gifting/)
    expect(response.body).to match(
      /Comparte la reserva de tu regalo|Share your gift reservation/
    )
  end
end
