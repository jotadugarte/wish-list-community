# frozen_string_literal: true

module Api
  module V1
    # Upload/replace/delete the authenticated user's profile photo.
    # Traceability: [REQ-USER-005] [REQ-ARCH-001]
    class ProfilePhotosController < BaseController
      skip_after_action :verify_policy_scoped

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
      rescue ArgumentError => e
        render json: { error: e.message }, status: :unprocessable_content
      end

      # [REQ-USER-005] Clears the owner's profile photo.
      def destroy
        authorize current_user, :update_profile_photo?
        current_user.purge_profile_photo!
        head :no_content
      end
    end
  end
end
