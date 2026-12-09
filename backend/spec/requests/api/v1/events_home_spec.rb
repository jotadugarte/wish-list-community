# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] [REQ-WISH-007] O6A/O2A — Flutter events-home feed endpoint.
RSpec.describe "API v1 events home [REQ-ARCH-001] [REQ-WISH-007]", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, username: "api_events_home") }
  let(:today) { Date.new(2026, 12, 7) }
  let(:token) do
    post "/api/v1/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!",
      device_name: "Pixel"
    }, as: :json
    response.parsed_body["token"]
  end

  def auth_get(path, params: {})
    get path, params: params, headers: { "Authorization" => "Bearer #{token}" }
  end

  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 12, 0, 0)) { example.run }
  end

  it "returns upcoming cards + decorative Mon-first 7-day strip [REQ-WISH-007]" do
    create(:wishlist, owner: user, title: "API Monday", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: user, title: "API Tuesday", privacy_mode: "friends", event_date: today + 1)

    auth_get "/api/v1/events_home"
    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body["selected_date"]).to eq(today.iso8601)
    expect(body["weekday_strip"]["dates"].size).to eq(7)
    expect(body["weekday_strip"]["labels_es"]).to eq(%w[lun mar mié jue vie sáb dom])
    expect(body["cards"].map { |c| c["title"] }).to eq([ "API Monday", "API Tuesday" ])
    expect(body["cards"].first["wishlist_id"]).to be_present
    expect(body["empty"]).to eq(false)

    # date query must not filter the dashboard (decorative strip only)
    auth_get "/api/v1/events_home", params: { date: (today + 1).iso8601 }
    expect(response.parsed_body["selected_date"]).to eq(today.iso8601)
    expect(response.parsed_body["cards"].map { |c| c["title"] }).to eq([ "API Monday", "API Tuesday" ])
  end

  it "returns empty feed when no dated wishlists match" do
    auth_get "/api/v1/events_home"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["cards"]).to eq([])
    expect(response.parsed_body["empty"]).to eq(true)
  end

  it "returns truncated true when more than 100 upcoming cards match [REQ-WISH-007]" do
    max = EventsHomeFeed::MAX_CARDS
    (max + 1).times do |i|
      create(:wishlist, owner: user, title: "API Party #{i}", privacy_mode: "friends", event_date: today)
    end

    auth_get "/api/v1/events_home"
    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body["cards"].size).to eq(max)
    expect(body["truncated"]).to eq(true)
    expect(body["empty"]).to eq(false)
  end
end
