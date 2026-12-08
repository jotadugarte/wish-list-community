# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] [REQ-WISH-007] O1–O7 — AMANEE light placement vs Ñata guide + mockup.
RSpec.describe "AMANEE light color placement [REQ-ARCH-001] [REQ-WISH-007]", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:member) { create(:user, username: "light_place_member", locale: "es") }
  let(:today) { Date.new(2026, 12, 7) }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  around do |example|
    travel_to(Time.zone.local(2026, 12, 7, 12, 0, 0)) { example.run }
  end

  it "uses light AMANEE fondo #EBF3F6 on /app without dark appearance [REQ-ARCH-001]" do
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    body = response.body

    expect(body).to include('data-amanee-appearance="light"')
    expect(body).not_to include('data-amanee-appearance="dark"')
    expect(body).to include("--c-bg:#EBF3F6")
    expect(body).not_to include("--c-bg:#000000")
  end

  it "keeps bottom nav white with rounded top corners and no dark strip [REQ-ARCH-001]" do
    login_web!(member)
    get "/app"
    body = response.body

    expect(body).to include("amanee-tab-bar")
    expect(body).to match(/amanee-tab-bar[^>]*background:var\(--c-surface\)/)
    expect(body).to include("--c-surface:#FFFFFF")
    expect(body).to match(/amanee-tab-bar[^>]*(rounded-t|border-radius)/)
      .or match(/member-nav[^>]*(rounded-t|border-radius)/)
      .or match(/\.amanee-tab-bar[^{]*\{[^}]*border-radius/)
  end

  it "renders day circles white / selected olive [REQ-ARCH-001]" do
    create(:wishlist, owner: member, title: "Dia olive", privacy_mode: "friends", event_date: today)
    login_web!(member)
    get "/app"
    body = response.body

    expect(body).to include("weekday-chip")
    expect(body).to match(
      /weekday-chip[^>]*style="[^"]*background:var\(--c-primary\)/
    )
    expect(body).to match(
      /weekday-chip[^>]*style="[^"]*background:var\(--c-surface\)/
    )
    expect(body).not_to match(
      /weekday-chip[^>]*style="[^"]*background:var\(--c-pastel-mint\)/
    )
    expect(body).not_to match(/weekday-chip[^>]*opacity-80/)
  end

  it "keeps nav icon strokes consistent for star/plus/heart [REQ-ARCH-001]" do
    login_web!(member)
    get "/app"
    body = response.body

    %w[amanee-icon-star amanee-icon-plus amanee-icon-heart].each do |klass|
      expect(body).to include(klass)
    end
    stroke_widths = body.scan(%r{amanee-icon-(?:star|plus|heart)[\s\S]*?stroke-width="([0-9.]+)"}).flatten
    expect(stroke_widths.size).to eq(3)
    expect(stroke_widths.uniq.size).to eq(1)
  end

  it "uses primary ink for event-card secondary text on pastels [REQ-WISH-007]" do
    create(:wishlist, owner: member, title: "Contraste pastel", privacy_mode: "friends", event_date: today)
    login_web!(member)
    get "/app"
    css = Rails.root.join("app/assets/tailwind/application.css").read
    expect(css).to match(/\.event-card \.text-sm[^{]*\{[^}]*color:\s*var\(--c-primary\)/)
    expect(css).not_to match(/\.event-card \.text-sm[^{]*\{[^}]*color:\s*var\(--c-muted\)/)
    expect(response.body).to include("color:var(--c-primary)")
  end

  it "keeps truncated home footer fully opaque with primary ink [REQ-WISH-007]" do
    # Create more than featured capacity so truncated footer can appear.
    6.times do |i|
      create(
        :wishlist,
        owner: member,
        title: "Trunc #{i}",
        privacy_mode: "friends",
        event_date: today
      )
    end
    login_web!(member)
    get "/app"
    body = response.body
    expect(body).to include("truncated").or include("truncad")
    expect(body).not_to match(/opacity-80[^>]*>[^<]*(truncat|Trunc)/i)
    expect(body).not_to match(/class="[^"]*opacity-80[^"]*"[^>]*role="status"/)
  end
end
