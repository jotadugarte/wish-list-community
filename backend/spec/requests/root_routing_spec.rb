# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] O9A / O8A — `/` is the app entry; health stays on `/up`.
RSpec.describe "Root routing [REQ-ARCH-001]", type: :request do
  let(:member) { create(:user, username: "root_member") }

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  it "GET / when logged out redirects to login (O9A)" do
    get "/"
    expect(response).to redirect_to(new_session_path)
  end

  it "GET / when logged in redirects to member events home landing (O9A/O8A)" do
    login_web!(member)
    get "/"
    expect(response).to redirect_to(member_root_path)
  end

  it "GET /up remains the Rails health check (O9A)" do
    get "/up"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("OK").or match(/green|html/i)
  end
end
