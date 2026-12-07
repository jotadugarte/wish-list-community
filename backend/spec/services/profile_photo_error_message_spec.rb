# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProfilePhotoErrorMessage do
  it "maps processor/precondition failures to localized API photo keys [REQ-USER-005]" do
    I18n.with_locale(:es) do
      expect(described_class.for(ArgumentError.new("image exceeds 5000000 bytes")))
        .to eq(I18n.t("api.v1.errors.photo_too_large"))
      expect(described_class.for(ArgumentError.new("Pre-condition failed: filename required")))
        .to eq(I18n.t("api.v1.errors.photo_missing"))
      expect(described_class.for(RuntimeError.new("vips explode")))
        .to eq(I18n.t("api.v1.errors.photo_invalid"))
    end
  end
end
