# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Hotwire MemberWebShell [REQ-WISH-001]", type: :request do
  let(:member) { create(:user, username: "shell_member", locale: "es") }

  def login_web!(user)
    post "/session", params: { email_address: user.email_address, password: "SecurePassword123!" }
  end

  it "redirects guests from member shell to login (O12A)" do
    get "/app"
    expect(response).to redirect_to(new_session_path)
  end

  it "renders logged-in 3-tab chrome with avatar secondaries (O7A/O11A)" do
    login_web!(member)
    get "/app"
    expect(response).to have_http_status(:ok)
    body = response.body
    expect(body).to include("AMANEE")
    expect(body).to include("Listas")
    expect(body).to include("Agregar")
    expect(body).to include("Amigos")
    expect(body).to include("Mi cuenta")
    expect(body).to include('href="/app/wishlists"')
    expect(body).to include('href="/app/friends"')
    expect(body).to include('href="/app/notifications"')
    expect(body).to include('href="/app/settings"')
  end

  it "serves section shells for secondary and tab targets when logged in" do
    login_web!(member)
    %w[/app/wishlists /app/shared /app/friends /app/reservations /app/notifications /app/settings].each do |path|
      get path
      expect(response).to have_http_status(:ok), "expected 200 for #{path}"
      expect(response.body).to include("member-nav").or include("amanee-tab-bar")
    end
  end
end
