# frozen_string_literal: true

module Api
  module V1
    # Returns the authenticated user's profile on /api/v1/me.
    # Traceability: [REQ-AUTH-001], [REQ-USER-001]
    class ProfilesController < BaseController
      skip_after_action :verify_policy_scoped
      # [REQ-AUTH-001] Returns current user profile.
      def show
        authorize current_user, :show?
        # [REQ-AUTH-004] Clients need email_confirmed to unlock social UI (server still enforces).
        render json: current_user.public_profile_json.merge(
          email_confirmed: current_user.email_confirmed?
        ), status: :ok
      end
    end
  end
end
