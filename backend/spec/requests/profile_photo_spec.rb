# frozen_string_literal: true

require "rails_helper"
require "vips"

# [REQ-USER-005] [REQ-ARCH-001] O11A/O5A/FC1/R2 — upload + show profile photo (web + API).
RSpec.describe "User profile photo [REQ-USER-005]", type: :request do
  let(:owner) { create(:user, username: "avatar_owner") }
  let(:other) { create(:user, username: "avatar_other") }

  def png_upload(name: "avatar.png", width: 200, height: 200)
    image = Vips::Image.black(width, height).copy(interpretation: :srgb)
    tmp = Tempfile.new([ "upload", ".png" ])
    image.write_to_file(tmp.path)
    tmp.rewind
    Rack::Test::UploadedFile.new(tmp.path, "image/png", original_filename: name)
  end

  def login_web!(user)
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }
  end

  def api_token_for(user)
    post "/api/v1/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!",
      device_name: "spec"
    }, as: :json
    response.parsed_body.fetch("token")
  end

  it "settings upload attaches photo and shows it; /me exposes photo_url to owner only [REQ-USER-005]" do
    login_web!(owner)
    get "/app/settings"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("profile_photo").or include("avatar")

    post "/app/settings/profile_photo", params: { profile_photo: png_upload }
    expect(response).to have_http_status(:found).or have_http_status(:see_other)
    follow_redirect! if response.redirect?
    owner.reload
    expect(owner.profile_photo).to be_attached

    token = api_token_for(owner)
    get "/api/v1/me", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body["photo_url"]).to be_present
    expect(body["initials"]).to be_present
    expect(body).not_to have_key("email_address")

    other_token = api_token_for(other)
    get "/api/v1/users/#{owner.username}", headers: { "Authorization" => "Bearer #{other_token}" }
    expect(response).to have_http_status(:ok)
    public_body = response.parsed_body
    expect(public_body).not_to have_key("photo_url")
  end

  it "API multipart upload replaces photo and delete clears it [REQ-USER-005]" do
    token = api_token_for(owner)
    post "/api/v1/me/profile_photo",
         params: { profile_photo: png_upload },
         headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok).or have_http_status(:created)
    owner.reload
    expect(owner.profile_photo).to be_attached

    delete "/api/v1/me/profile_photo", headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:no_content).or have_http_status(:ok)
    owner.reload
    expect(owner.profile_photo).not_to be_attached
  end

  it "unauthenticated clients cannot upload a profile photo [REQ-USER-005]" do
    post "/api/v1/me/profile_photo", params: { profile_photo: png_upload }
    expect(response).to have_http_status(:unauthorized)
  end

  it "API rejects corrupt image bytes with 422 instead of 500 [REQ-USER-005]" do
    token = api_token_for(owner)
    bad = Tempfile.new([ "bad", ".png" ])
    bad.write("not-an-image")
    bad.rewind
    upload = Rack::Test::UploadedFile.new(bad.path, "image/png", original_filename: "bad.png")

    post "/api/v1/me/profile_photo",
         params: { profile_photo: upload },
         headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body["error"]).to eq(I18n.t("api.v1.errors.photo_invalid"))
    expect(response.parsed_body["error"]).not_to match(/Vips|ImageProcessing|exceeds/i)
  ensure
    bad&.close!
  end

  it "member settings maps processor failures to I18n alerts [REQ-USER-005]" do
    login_web!(owner)
    I18n.with_locale(:es) do
      allow(ProfilePhotoProcessor).to receive(:attach!).and_raise(ArgumentError, "image exceeds 5000000 bytes")
      post "/app/settings/profile_photo", params: { profile_photo: png_upload }
      expect(response).to have_http_status(:found).or have_http_status(:see_other)
      follow_redirect! if response.redirect?
      expect(response.body).to include(I18n.t("member.settings.photo_too_large", locale: :es))
      expect(response.body).not_to include("image exceeds")
    end
  end
end
