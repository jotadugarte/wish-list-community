# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Group Co-Gifting product locales [REQ-COGIFT-001]" do
  it "locks English product label and share copy without Cooperacha" do
    I18n.with_locale(:en) do
      expect(I18n.t("group_co_gifting.label")).to eq("Co-Gifting")
      expect(I18n.t("group_co_gifting.start")).to eq("Start Co-Gifting")
      expect(I18n.t("group_co_gifting.description")).to include("split equally")
      expect(I18n.t("group_co_gifting.label")).not_to match(/Cooperacha/i)
      expect(I18n.t("group_co_gifting.description")).not_to match(/Cooperacha/i)
    end
  end

  it "locks Spanish product label and share copy without Cooperacha" do
    I18n.with_locale(:es) do
      expect(I18n.t("group_co_gifting.label")).to eq("Regalo en Equipo")
      expect(I18n.t("group_co_gifting.start")).to eq("Iniciar Regalo en Equipo")
      expect(I18n.t("group_co_gifting.description")).to include("partes iguales")
      expect(I18n.t("group_co_gifting.label")).not_to match(/Cooperacha/i)
      expect(I18n.t("group_co_gifting.description")).not_to match(/Cooperacha/i)
    end
  end

  it "keeps stable label_key independent of display wording" do
    # API continues to emit the rename-safe key; clients resolve via locales/AppStrings.
    expect(I18n.exists?("group_co_gifting.label", :en)).to be(true)
    expect(I18n.exists?("group_co_gifting.label", :es)).to be(true)
  end
end
