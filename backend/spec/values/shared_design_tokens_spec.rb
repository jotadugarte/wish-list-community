# frozen_string_literal: true

require "rails_helper"

RSpec.describe SharedDesignTokens do
  describe ".load [REQ-ARCH-001]" do
    it "reads the shared file and exposes a version stamp [REQ-ARCH-001]" do
      catalog = described_class.load

      expect(catalog.version).to match(/\A\d{4}-\d{2}-\d{2}\./)
      expect(catalog.default_palette_id).to eq("01")
      expect(catalog.default_typography_id).to eq("01")
      expect(catalog.default_icon_style_id).to eq("01")
      expect(catalog.default_nav_structure_id).to eq("D")
      expect(catalog.app_name).to eq("AMANEE")
      expect(catalog.nav_labels(locale: "es")).to eq(%w[Listas Agregar Amigos])
      expect(catalog.nav_labels(locale: "en")).to eq(%w[Lists Add Friends])
    end

    it "exposes AMANEE palette 01 colors for light and dark [REQ-ARCH-001]" do
      catalog = described_class.load

      expect(catalog.hex(palette_id: "01", appearance: "light", role: "primary")).to eq("#4A5F30")
      expect(catalog.hex(palette_id: "01", appearance: "light", role: "bg")).to eq("#EBF3F6")
      expect(catalog.hex(palette_id: "01", appearance: "dark", role: "primary")).to eq("#4A5F30")
      expect(catalog.hex(palette_id: "01", appearance: "dark", role: "bg")).to eq("#000000")
      expect(catalog.palette_ids).to eq((1..20).map { |n| format("%02d", n) })
    end

    it "exposes AMANEE pastel card surfaces from the zip [REQ-ARCH-001]" do
      catalog = described_class.load

      expect(catalog.pastel_hex("cream")).to eq("#FFF4DF")
      expect(catalog.pastel_hex("rose")).to eq("#EED2CE")
      expect(catalog.pastel_hex("lavender")).to eq("#DCD4F8")
      expect(catalog.pastel_hex("mint")).to eq("#DCF0C3")
    end

    it "builds bounded CSS variables for the active appearance [REQ-ARCH-001]" do
      catalog = described_class.load
      variables = catalog.css_variables(palette_id: "01", appearance: "light")

      expect(variables.fetch("--c-primary")).to eq("#4A5F30")
      expect(variables.fetch("--c-bg")).to eq("#EBF3F6")
      expect(variables.fetch("--c-pastel-lavender")).to eq("#DCD4F8")
      expect(variables.size).to be <= SharedDesignTokens::MAX_COLOR_ROLES + SharedDesignTokens::MAX_PASTEL_SURFACES
    end

    it "exposes Fredoka / Plus Jakarta Sans typography CSS variables [REQ-ARCH-001]" do
      catalog = described_class.load
      families = catalog.typography_families
      variables = catalog.typography_css_variables

      expect(families.fetch("heading")).to eq("Fredoka")
      expect(families.fetch("body")).to eq("Plus Jakarta Sans")
      expect(variables.fetch("--font-heading")).to include("Fredoka")
      expect(variables.fetch("--font-body")).to include("Plus Jakarta Sans")
    end
  end
end
