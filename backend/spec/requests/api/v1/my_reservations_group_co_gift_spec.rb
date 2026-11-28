# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::MyReservations group co-gift [REQ-COGIFT-004]", type: :request do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 4) }

  def auth_header(user)
    { "Authorization" => "Bearer #{ApiToken.issue_for!(user).last}" }
  end

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
    pool = GroupCoGiftService.create_pool!(reservation: reservation, actor: reserver)
    m = GroupCoGiftService.invite!(pool: pool, actor: reserver, invitee: friend)
    GroupCoGiftService.accept!(membership: m, actor: friend)
  end

  it "lists the hold for accepted pool members with group_co_gift [REQ-COGIFT-004] O3B" do
    get "/api/v1/my_reservations", headers: auth_header(friend)
    expect(response).to have_http_status(:ok)
    rows = response.parsed_body.fetch("reservations")
    expect(rows.size).to eq(1)
    expect(rows.first["id"]).to eq(reservation.id)
    expect(rows.first["group_co_gift"]).to be_present
    expect(rows.first).not_to have_key("private_note")
  end
end
