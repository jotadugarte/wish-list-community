# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::GroupCoGifts [REQ-COGIFT-001]", type: :request do
  let(:owner) { create(:user) }
  let(:reserver) { create(:user) }
  let(:friend) { create(:user) }
  let(:wishlist) { create(:wishlist, owner: owner, privacy_mode: "friends") }
  let(:item) { create(:item, wishlist: wishlist) }
  let(:reservation) { create(:reservation, item: item, user: reserver, status: "active", estimated_date: Date.current + 5) }
  def auth_headers(user)
    { "Authorization" => "Bearer #{ApiToken.issue_for!(user).last}" }
  end

  before do
    Friendship.create!(requester: owner, addressee: reserver, status: "accepted")
    Friendship.create!(requester: owner, addressee: friend, status: "accepted")
    Friendship.create!(requester: reserver, addressee: friend, status: "accepted")
  end

  it "creates pool, invites, accepts [REQ-COGIFT-002]" do
    post "/api/v1/reservations/#{reservation.id}/group_co_gifts", headers: auth_headers(reserver)
    expect(response).to have_http_status(:created)
    pool_id = response.parsed_body.fetch("group_co_gift").fetch("id")

    post "/api/v1/group_co_gifts/#{pool_id}/invite",
         params: { invitee_id: friend.id },
         headers: auth_headers(reserver),
         as: :json
    expect(response).to have_http_status(:created)
    membership_id = response.parsed_body.fetch("membership").fetch("id")

    post "/api/v1/group_co_gift_memberships/#{membership_id}/accept", headers: auth_headers(friend)
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("membership", "status")).to eq("accepted")
  end
end
