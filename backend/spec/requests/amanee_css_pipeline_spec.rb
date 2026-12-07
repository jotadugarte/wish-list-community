# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] FC5 — Tailwind/CSS pipeline must serve session + member layout utilities.
RSpec.describe "AMANEE web CSS pipeline [REQ-ARCH-001]", type: :request do
  SESSION_LAYOUT_UTILITIES = %w[
    .w-full
    .max-w-md
    .space-y-4
    .text-2xl
    .font-semibold
    .text-sm
    .space-x-3
  ].freeze

  def stylesheet_href_from(html)
    hrefs = html.scan(/href="([^"]+\.css[^"]*)"/).flatten
    expect(hrefs).not_to be_empty, "expected a stylesheet link on the page"
    tailwind = hrefs.find { |href| href.include?("tailwind") }
    expect(tailwind).to be_present, "expected a Tailwind stylesheet link (got #{hrefs.inspect})"
    tailwind
  end

  def fetch_stylesheet!(href)
    path = href.start_with?("http") ? URI(href).path : href
    get path
    expect(response).to have_http_status(:ok), "expected stylesheet #{path} to be served"
    response.body
  end

  it "GET /session/new includes a stylesheet and login layout utilities (FC5)" do
    get "/session/new"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("stylesheet")

    css = fetch_stylesheet!(stylesheet_href_from(response.body))
    SESSION_LAYOUT_UTILITIES.each do |utility|
      expect(css).to include(utility), "expected #{utility} in served CSS (login must not be unstyled)"
    end
  end

  it "member shell stylesheet also includes core layout utilities used by forms (FC5)" do
    user = create(:user, username: "css_pipeline_member")
    post "/session", params: {
      email_address: user.email_address,
      password: "SecurePassword123!"
    }

    get "/app/wishlists"
    expect(response).to have_http_status(:ok).or have_http_status(:found)
    body = response.redirect? ? (follow_redirect! && response.body) : response.body
    expect(body).to include("stylesheet")

    css = fetch_stylesheet!(stylesheet_href_from(body))
    expect(css).to include(".flex")
    expect(css).to include(".mx-auto")
    SESSION_LAYOUT_UTILITIES.first(3).each do |utility|
      expect(css).to include(utility), "expected #{utility} available to member shell"
    end
  end
end
