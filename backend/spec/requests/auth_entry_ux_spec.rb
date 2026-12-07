# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Auth entry UX [REQ-AUTH-005]", type: :request do
  let(:return_to) { "/s/token_auth005_return" }

  describe "GET /session/new" do
    it "shows a quiet signup CTA to /signup/new [REQ-AUTH-005]" do
      get "/session/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('href="/signup/new"').or include("/signup/new")
      expect(response.body).to include("amanee-auth-signup-link")
    end

    it "forwards allowlisted return_to into the signup CTA [REQ-AUTH-005] [REQ-WISH-005]" do
      get "/session/new", params: { return_to: return_to }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("/signup/new")
      expect(response.body).to include(CGI.escape(return_to)).or include(return_to)
    end

    it "opens Terms/Privacy in a new tab with noopener [REQ-AUTH-005] [REQ-AUTH-002]" do
      get "/session/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to match(%r{href="/terms"[^>]*target="_blank"})
        .or match(%r{target="_blank"[^>]*href="/terms"})
      expect(response.body).to include("noopener")
      expect(response.body).to match(%r{href="/privacy"[^>]*target="_blank"})
        .or match(%r{target="_blank"[^>]*href="/privacy"})
    end

    it "marks primary submit and Crear cuenta with press feedback hook [REQ-AUTH-005]" do
      get "/session/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("amanee-auth-press")
    end
  end

  describe "GET /signup/new" do
    it "shows a quiet login CTA to /session/new [REQ-AUTH-005]" do
      get "/signup/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("/session/new")
      expect(response.body).to include("amanee-auth-login-link")
    end

    it "forwards allowlisted return_to into the login CTA [REQ-AUTH-005] [REQ-WISH-005]" do
      get "/signup/new", params: { return_to: return_to }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("/session/new")
      expect(response.body).to include(CGI.escape(return_to)).or include(return_to)
    end

    it "opens Terms/Privacy in a new tab with noopener [REQ-AUTH-005] [REQ-AUTH-002]" do
      get "/signup/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to match(%r{href="/terms"[^>]*target="_blank"})
        .or match(%r{target="_blank"[^>]*href="/terms"})
      expect(response.body).to include("noopener")
      expect(response.body).to match(%r{href="/privacy"[^>]*target="_blank"})
        .or match(%r{target="_blank"[^>]*href="/privacy"})
    end

    it "marks primary submit with press feedback hook [REQ-AUTH-005]" do
      get "/signup/new"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("amanee-auth-press")
    end
  end
end
