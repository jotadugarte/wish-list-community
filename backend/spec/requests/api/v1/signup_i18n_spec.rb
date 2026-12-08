# frozen_string_literal: true

require "rails_helper"

# API signup validation errors must follow the requested locale (es/en keys).
# Traceability: [REQ-AUTH-002], [REQ-USER-001], [REQ-USER-002]
RSpec.describe "API v1 Signup i18n", type: :request do
  let(:password) { "SecurePassword123!" }
  let(:valid_payload) do
    {
      email_address: "nata@example.com",
      username: "ceci_nata",
      password: password,
      password_confirmation: password,
      locale: "es",
      time_zone: "America/Costa_Rica",
      terms_accepted: true
    }
  end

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

  it "returns Spanish uniqueness errors for duplicate email/username [REQ-USER-001] [REQ-USER-002]" do
    post "/api/v1/signup",
         params: valid_payload.merge(email_address: "taken@example.com", username: "taken_user"),
         as: :json

    expect(response).to have_http_status(:unprocessable_content)
    errors = response.parsed_body["errors"].join(" ")
    expect(errors).not_to match(/translation missing/i)
    expect(errors).not_to include("has already been taken")
    expect(errors).to match(/ya est[aá]/i)
  end

  it "returns the Spanish terms_required message [REQ-AUTH-002]" do
    post "/api/v1/signup", params: valid_payload.merge(terms_accepted: false), as: :json

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body["errors"]).to include(
      I18n.t("api.v1.errors.terms_required", locale: :es)
    )
  end
end
