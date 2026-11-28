# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1 activity received gift tip [REQ-ACT-006]", type: :request do
  let(:creator) { create(:user) }
  let(:carlos) { create(:user) }
  let(:ana) { create(:user) }
  let(:creator_headers) { { "Authorization" => "Bearer #{ApiToken.issue_for!(creator).last}" } }
  let(:carlos_headers) { { "Authorization" => "Bearer #{ApiToken.issue_for!(carlos).last}" } }
  let(:ana_headers) { { "Authorization" => "Bearer #{ApiToken.issue_for!(ana).last}" } }

  def open_activity_via_api!(creator_hide: false)
    post "/api/v1/activities",
         params: {
           activity: {
             name: "Tip #{SecureRandom.hex(4)}",
             currency: "CRC",
             assignment_mode: "open_gifting",
             visibility_mode: "all_participants",
             reservation_visibility: "hidden_from_recipient",
             budget_mode: "none",
             hide_received_gift_tip: creator_hide
           }
         },
         headers: creator_headers
    expect(response).to have_http_status(:created)
    Activity.find(response.parsed_body["activity"]["id"])
  end

  it "create sets creator opt-out; accept sets join opt-out; wishlist show includes tip titles [REQ-ACT-006] [O2A] [FC2A]" do
    past = open_activity_via_api!
    post "/api/v1/activities/#{past.id}/participants", params: { user_id: ana.id }, headers: creator_headers
    post "/api/v1/activities/#{past.id}/participants/accept", headers: ana_headers
    post "/api/v1/activities/#{past.id}/arrancar", headers: creator_headers

    ana_list = Wishlist.find_by!(activity_id: past.id, owner_id: ana.id)
    item = create(:item, wishlist: ana_list, title: "Auriculares")
    GiftRecord.create!(item: item, gifter: creator, status: "received_confirmed")

    current = open_activity_via_api!
    post "/api/v1/activities/#{current.id}/participants", params: { user_id: carlos.id }, headers: creator_headers
    post "/api/v1/activities/#{current.id}/participants/accept", headers: carlos_headers
    post "/api/v1/activities/#{current.id}/participants", params: { user_id: ana.id }, headers: creator_headers
    post "/api/v1/activities/#{current.id}/participants/accept",
         params: { hide_received_gift_tip: false },
         headers: ana_headers
    post "/api/v1/activities/#{current.id}/arrancar", headers: creator_headers

    ana_current = Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
    get "/api/v1/activities/#{current.id}/wishlists/#{ana_current.id}", headers: carlos_headers
    expect(response).to have_http_status(:ok)
    tip = response.parsed_body["wishlist"]["received_gift_tip"]
    expect(tip["titles"]).to eq([ "Auriculares" ])
    expect(tip.keys).to eq([ "titles" ])
  end

  it "omits tip when target opted out at accept [REQ-ACT-006] [O6]" do
    past = open_activity_via_api!
    post "/api/v1/activities/#{past.id}/participants", params: { user_id: ana.id }, headers: creator_headers
    post "/api/v1/activities/#{past.id}/participants/accept", headers: ana_headers
    post "/api/v1/activities/#{past.id}/arrancar", headers: creator_headers
    item = create(:item, wishlist: Wishlist.find_by!(activity_id: past.id, owner_id: ana.id), title: "X")
    GiftRecord.create!(item: item, gifter: creator, status: "received_confirmed")

    current = open_activity_via_api!
    post "/api/v1/activities/#{current.id}/participants", params: { user_id: carlos.id }, headers: creator_headers
    post "/api/v1/activities/#{current.id}/participants/accept", headers: carlos_headers
    post "/api/v1/activities/#{current.id}/participants", params: { user_id: ana.id }, headers: creator_headers
    post "/api/v1/activities/#{current.id}/participants/accept",
         params: { hide_received_gift_tip: true },
         headers: ana_headers
    post "/api/v1/activities/#{current.id}/arrancar", headers: creator_headers

    ana_current = Wishlist.find_by!(activity_id: current.id, owner_id: ana.id)
    get "/api/v1/activities/#{current.id}/wishlists/#{ana_current.id}", headers: carlos_headers
    expect(response.parsed_body["wishlist"]).not_to have_key("received_gift_tip")
  end

  it "create honors creator hide_received_gift_tip [REQ-ACT-006] [FC2A]" do
    activity = open_activity_via_api!(creator_hide: true)
    creator_row = activity.participants.find_by!(user: creator)
    expect(creator_row.hide_received_gift_tip).to eq(true)
  end

  it "has no participant tip PATCH route after join [REQ-ACT-006] [O7A]" do
    activity = open_activity_via_api!
    patch "/api/v1/activities/#{activity.id}/participants/me",
          params: { hide_received_gift_tip: true },
          headers: creator_headers
    expect(response).to have_http_status(:not_found)
  end
end
