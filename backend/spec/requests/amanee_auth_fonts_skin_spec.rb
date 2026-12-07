# frozen_string_literal: true

require "rails_helper"

# [REQ-ARCH-001] O2A/O3A/O9A/R1 — AMANEE webfonts + auth form visibility (Ñata gaps step 1).
RSpec.describe "AMANEE auth fonts and form skin [REQ-ARCH-001]", type: :request do
  AUTH_FIELD_UTILITIES = %w[
    .rounded-lg
    .border
    .bg-white
    .px-3
    .py-2
  ].freeze

  AUTH_SUBMIT_UTILITIES = %w[
    .rounded-full
    .px-4
    .py-2
    .font-semibold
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

  def expect_amanee_webfonts!(html)
    expect(html).to match(/Fredoka/i), "expected Fredoka webfont load/reference (O9A)"
    expect(html).to match(/Plus Jakarta Sans|Plus\+Jakarta\+Sans/i),
                    "expected Plus Jakarta Sans webfont load/reference (O9A)"
  end

  def expect_visible_auth_controls!(html)
    expect(html).to include('type="email"').or include("email_address")
    expect(html).to match(/<(input|button)[^>]+type="submit"/i).or include("submit")

    field_markup = html.scan(/<(?:input|textarea)[^>]*>/i).join("\n")
    expect(field_markup).to match(/\bborder\b/), "auth inputs need a visible border utility (R1)"
    expect(field_markup).to match(/\bbg-white\b|\bbg-\[|\bstyle="[^"]*background/i),
                            "auth inputs need a visible background (not preflight-transparent)"
    expect(field_markup).to match(/\bpx-\d|\bpy-\d|\bp-\d|\bpadding/i),
                            "auth inputs need padding so they are tappable/readable"

    submit_markup = html.scan(/<(?:input|button)\b[^>]*>/i).find do |tag|
      tag.match?(/type=["']submit["']/i) || tag.match?(/name=["']commit["']/i)
    end.to_s
    expect(submit_markup).not_to be_blank, "expected a submit control on the auth form"
    expect(submit_markup).to match(/\b(rounded-full|rounded-lg|bg-)/i),
                             "auth submit needs visible button skin classes"
  end

  shared_examples "auth page with fonts and visible controls" do |path|
    it "GET #{path} loads Fredoka/Plus Jakarta and skins inputs/submit (O9A/R1) [REQ-ARCH-001]" do
      get path
      expect(response).to have_http_status(:ok)
      body = response.body

      expect_amanee_webfonts!(body)
      expect_visible_auth_controls!(body)

      css = fetch_stylesheet!(stylesheet_href_from(body))
      (AUTH_FIELD_UTILITIES + AUTH_SUBMIT_UTILITIES).each do |utility|
        expect(css).to include(utility), "expected #{utility} in served CSS so auth skin is not purged (R1)"
      end
    end
  end

  include_examples "auth page with fonts and visible controls", "/session/new"
  include_examples "auth page with fonts and visible controls", "/signup/new"

  it "application and member layouts declare AMANEE brand typeface CSS variables (O9A) [REQ-ARCH-001]" do
    get "/session/new"
    expect(response).to have_http_status(:ok)
    expect(response.body).to match(/--font-heading|--c-font-heading|font-family:[^;]*Fredoka/i)
    expect(response.body).to match(/--font-body|--c-font-body|font-family:[^;]*Plus Jakarta/i)
  end
end
