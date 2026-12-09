# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] [REQ-WISH-007] O5A–O15A / O12A / FC5 — events home + 3-tab member chrome.
RSpec.describe "Member events home shell [REQ-ARCH-001] [REQ-WISH-007]", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:member) { create(:user, username: "events_home_member", locale: "es") }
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

  it "lands /app on events home with logo, 3 tabs, avatar secondaries, and weekday strip" do
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    body = response.body

    expect(body).to include("AMANEE").or include(I18n.t("member.shell.app_name", locale: :es))
    expect(body).to include('href="/app"')
    expect(body).to include("Listas")
    expect(body).to include("Agregar")
    expect(body).to include("Amigos")
    expect(body).to include("Mi cuenta").or include("cuenta")
    expect(body).to include('href="/app/notifications"')
    expect(body).to include('href="/app/reservations"')
    expect(body).to include('href="/app/shared"')
    expect(body).to include('href="/app/settings"')
    expect(body).to include('href="/app/activities"')
    expect(body).to include("Nueva lista").or include("nueva lista")
    expect(body).to include("Nuevo regalo").or include("nuevo regalo")
    %w[lun mar mié jue vie sáb dom].each { |label| expect(body).to include(label) }
    expect(body).to include("weekday-chip")
    expect(body).to include('aria-current="date"')
    expect(body).not_to include("date=#{today}")
  end

  it "shows empty state CTA when no upcoming event_date wishlists match (O12A)" do
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    expect(response.body).to match(/crear|create|lista/i)
    expect(response.body).to include('href="/app/wishlists/new"').or include("/app/wishlists/new")
  end

  it "keeps weekday chips decorative — cards ignore date param [REQ-WISH-007]" do
    create(:wishlist, owner: member, title: "Lunes fiesta", privacy_mode: "friends", event_date: today)
    create(:wishlist, owner: member, title: "Martes fiesta", privacy_mode: "friends", event_date: today + 1)
    login_web!(member)

    get "/app"
    expect(response.body).to include("Lunes fiesta")
    expect(response.body).to include("Martes fiesta")
    expect(response.body).not_to match(/href="[^"]*date=#{Regexp.escape(today.iso8601)}"/)

    get "/app", params: { date: (today + 1).iso8601 }
    expect(response.body).to include("Lunes fiesta")
    expect(response.body).to include("Martes fiesta")
  end

  it "uses primary ink on pastel EventCards under light AMANEE appearance [REQ-WISH-007]" do
    create(:wishlist, owner: member, title: "Contraste fiesta", privacy_mode: "friends", event_date: today)
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-amanee-appearance="light"')
    expect(response.body).to include("--c-bg:#EBF3F6")
    expect(response.body).to include("color:var(--c-primary)")
    expect(response.body).not_to match(/event-card[^>]*color:var\(--c-text\)/)
  end
end
