# frozen_string_literal: true

require "rails_helper"

# UX polish for signup: Spanish i18n validation copy, password retention on terms failure,
# and password visibility toggles on auth surfaces.
# Traceability: [REQ-AUTH-002], [REQ-AUTH-005], [REQ-USER-001], [REQ-USER-002]
RSpec.describe "Web signup UX polish", type: :request do
  let(:password) { "SecurePassword123!" }
  let(:base_params) do
    {
      email_address: "nueva@example.com",
      username: "nueva_cuenta",
      password: password,
      password_confirmation: password,
      locale: "es"
    }
  end

  describe "POST /signup without terms [REQ-AUTH-002]" do
    it "keeps submitted password fields and shows the localized terms error" do
      post "/signup", params: base_params.merge(terms_accepted: "0")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include(I18n.t("api.v1.errors.terms_required", locale: :es))
      expect(response.body).to match(/name="password"[^>]*value="#{Regexp.escape(password)}"/)
      expect(response.body).to match(/name="password_confirmation"[^>]*value="#{Regexp.escape(password)}"/)
      expect(response.body).to include('value="nueva@example.com"')
      expect(response.body).to include('value="nueva_cuenta"')
    end
  end

  describe "POST /signup with taken username in Spanish [REQ-USER-001] [REQ-USER-002]" do
    before do
      User.create!(
        email_address: "taken@example.com",
        username: "taken_user",
        password: password,
        password_confirmation: password,
        locale: "es",
        time_zone: "UTC",
        terms_accepted_at: Time.current
      )
    end

    it "renders clear Spanish uniqueness errors without missing-translation dumps" do
      post "/signup", params: base_params.merge(
        email_address: "taken@example.com",
        username: "taken_user",
        terms_accepted: "1"
      )

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).not_to match(/translation missing/i)
      expect(response.body).not_to include("has already been taken")
      expect(response.body).to match(/ya est[aá]/i)
    end
  end

  describe "password visibility toggles [REQ-AUTH-005]" do
    it "exposes a password-visibility control on login" do
      get "/session/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-controller="password-visibility"')
      expect(response.body).to include("password-visibility-toggle")
    end

    it "exposes password-visibility controls on signup" do
      get "/signup/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('data-controller="password-visibility"')
      expect(response.body.scan("password-visibility-toggle").size).to be >= 2
    end
  end
end
