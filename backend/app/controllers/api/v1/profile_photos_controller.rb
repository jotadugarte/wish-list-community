# frozen_string_literal: true

module Api
  module V1
    # Upload/replace/delete the authenticated user's profile photo.
    # Traceability: [REQ-USER-005] [REQ-ARCH-001]
    class ProfilePhotosController < BaseController
      skip_after_action :verify_policy_scoped

      rate_limit to: 20, within: 3.minutes, only: %i[create destroy],
                 name: "api_profile_photos_write",
                 by: -> { current_user&.id || request.remote_ip },
                 with: -> {
                   render json: { error: I18n.t("api.v1.errors.rate_limited") },
                          status: :too_many_requests
                 }

      # [REQ-USER-005] Multipart upload replaces the owner's profile photo.
      def create
        authorize current_user, :update_profile_photo?
        file = params[:profile_photo]
        raise ArgumentError, "Pre-condition failed: profile_photo required" if file.blank?

        ProfilePhotoProcessor.attach!(
          user: current_user,
          io: file.tempfile,
          filename: file.original_filename
        )
        render json: current_user.auth_session_json, status: :ok
      rescue ArgumentError, ImageProcessing::Error, Vips::Error => e
        render json: { error: photo_error_for(e) }, status: :unprocessable_content
      end

      # [REQ-USER-005] Clears the owner's profile photo.
      def destroy
        authorize current_user, :update_profile_photo?
        current_user.purge_profile_photo!
        head :no_content
      end

      private

      # [REQ-USER-005] Localized API errors — never leak English processor strings.
      def photo_error_for(error)
        message = error.message.to_s
        return I18n.t("api.v1.errors.photo_too_large") if message.match?(/exceeds/i)
        return I18n.t("api.v1.errors.photo_missing") if message.match?(/empty|required|Pre-condition/i)

        I18n.t("api.v1.errors.photo_invalid")
      end
    end
  end
end
