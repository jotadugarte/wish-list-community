# frozen_string_literal: true

require "rails_helper"

# [REQ-ADM-001] [REQ-ARCH-001] Admin brand guide may preview dark; member product stays light.
RSpec.describe ApplicationHelper, "#amanee_appearance", type: :helper do
  def stub_controller_path(path)
    allow(helper).to receive(:controller).and_return(
      instance_double(ActionController::Base, controller_path: path)
    )
  end

  it "allows dark when content_for requests it under an admin controller [REQ-ADM-001]" do
    stub_controller_path("admin/style_guides")
    helper.content_for(:amanee_appearance, "dark")

    expect(helper.amanee_appearance).to eq("dark")
  end

  it "falls back to light for unknown admin appearance values [REQ-ADM-001]" do
    stub_controller_path("admin/style_guides")
    helper.content_for(:amanee_appearance, "neon")

    expect(helper.amanee_appearance).to eq("light")
  end

  it "forces light on member surfaces even when content_for asks for dark [REQ-ARCH-001]" do
    stub_controller_path("member/home")
    helper.content_for(:amanee_appearance, "dark")

    expect(helper.amanee_appearance).to eq("light")
  end
end
