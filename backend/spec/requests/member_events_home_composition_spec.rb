# frozen_string_literal: true

require "rails_helper"

# [REQ-WISH-007] [REQ-ARCH-001] O4A–O8A/FC5/R3 — Ñata home composition (web).
RSpec.describe "Member events home composition [REQ-WISH-007]", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:member) { create(:user, username: "home_comp_member", locale: "es") }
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

  it "renders circular weekday chips, featured/proximos split, gift icon, avatar, and star/+/heart nav [REQ-WISH-007]" do
    3.times do |i|
      create(
        :wishlist,
        owner: member,
        title: "Evento #{i + 1}",
        privacy_mode: "friends",
        event_date: today
      )
    end

    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    body = response.body

    expect(body).to include("weekday-chip")
    expect(body).to match(/rounded-full/)
    expect(body).to include("amanee-home-avatar").or include("profile_avatar").or include("amanee-avatar")
    expect(body).to include("amanee-account-menu")
    expect(body).to include("amanee-logo").or include("AMANEE")
    # One in-page brand+avatar affordance on home (chrome header omitted).
    expect(body.scan(/amanee-home-avatar/).size).to eq(1)
    expect(body.scan(/amanee-logo/).size).to eq(1)
    # Chrome layout header omitted; only the in-page brand <header> remains.
    expect(body).not_to match(/<header class="[^"]*border-b/)
    expect(body.scan(/<header\b/).size).to eq(1)
    expect(body).to include("amanee-tab-bar")
    expect(body).to include("--c-surface")
    expect(body).to include("events-featured").or include("featured-events")
    expect(body).to include("proximos").or include("upcoming").or include("Próximos").or include("Upcoming")
    expect(body.scan(/event-card/).size).to be >= 2
    expect(body).to include("gift").or include("card_giftcard").or include("amanee-gift-icon")
    expect(body).to include("color-mix").or include("var(--c-primary)")
    expect(body).to match(/tab-lists[^>]*(star|★|icon-star)|icon-star|nav-star/i)
      .or include("amanee-icon-star")
    expect(body).to include("amanee-icon-plus").or match(/tab-add[^>]*\+|icon-plus/)
    expect(body).to include("amanee-icon-heart").or match(/tab-friends[^>]*(heart|♡)|icon-heart/)
    expect(body).to include('data-amanee-appearance="light"')
    expect(body).not_to include('data-amanee-appearance="dark"')
    # Locale-driven abbrevs already present for es; ensure no English Mon.. hardcode when locale es
    expect(body).not_to match(/>\s*Mon\s*</)
  end

  it "uses English weekday abbreviations when the user locale is en [REQ-WISH-007]" do
    member.update!(locale: "en")
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    %w[Mon Tue Wed Thu Fri Sat Sun].each do |label|
      expect(response.body).to include(label)
    end
    expect(response.body).not_to include(">lun<")
  end
end
