# frozen_string_literal: true

module Member
  # Hotwire profile photo upload from Settings (FC1).
  # Traceability: [REQ-USER-005]
  class ProfilePhotosController < BaseController
    rate_limit to: 20, within: 3.minutes, only: %i[create destroy],
               name: "member_profile_photo",
               by: -> { current_user&.id || request.remote_ip },
               with: -> {
                 redirect_back fallback_location: member_settings_path,
                               alert: I18n.t("api.v1.errors.rate_limited"),
                               status: :see_other
               }

    def create
      authorize current_user, :update_profile_photo?
      file = params[:profile_photo]
      if file.blank?
        redirect_to member_settings_path, alert: I18n.t("member.settings.photo_missing"), status: :see_other
        return
      end

      ProfilePhotoProcessor.attach!(
        user: current_user,
        io: file.tempfile,
        filename: file.original_filename
      )
      redirect_to member_settings_path, notice: I18n.t("member.settings.photo_updated"), status: :see_other
    rescue ArgumentError, ImageProcessing::Error, Vips::Error => e
      redirect_to member_settings_path, alert: photo_alert_for(e), status: :see_other
    end

    def destroy
      authorize current_user, :update_profile_photo?
      current_user.purge_profile_photo!
      redirect_to member_settings_path, notice: I18n.t("member.settings.photo_removed"), status: :see_other
    end

    private

    # [REQ-USER-005] Never surface raw English processor/precondition text to the UI.
    def photo_alert_for(error)
      message = error.message.to_s
      return I18n.t("member.settings.photo_too_large") if message.match?(/exceeds/i)
      return I18n.t("member.settings.photo_missing") if message.match?(/empty|required|Pre-condition/i)

      I18n.t("member.settings.photo_invalid")
    end
  end
end
