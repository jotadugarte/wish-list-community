# frozen_string_literal: true

# Shared localized copy for profile-photo upload failures (API + Hotwire).
# Traceability: [REQ-USER-005]
class ProfilePhotoErrorMessage
  def self.for(error)
    message = error.message.to_s
    return I18n.t("api.v1.errors.photo_too_large") if message.match?(/exceeds/i)
    return I18n.t("api.v1.errors.photo_missing") if message.match?(/empty|required|Pre-condition/i)

    I18n.t("api.v1.errors.photo_invalid")
  end
end
