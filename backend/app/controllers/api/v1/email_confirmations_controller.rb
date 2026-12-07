# frozen_string_literal: true

module Api
  module V1
    # Authenticated resend of the confirmation email (O5A).
    # Traceability: [REQ-AUTH-004]
    class EmailConfirmationsController < BaseController
      skip_after_action :verify_policy_scoped
      rate_limit to: 5, within: 3.minutes, only: :create, name: "api_email_confirmation_resend",
                 by: -> { current_user&.id || request.remote_ip }, with: -> {
        render json: { error: I18n.t("api.v1.errors.rate_limited"), error_key: "rate_limited" },
               status: :too_many_requests
      }

      # [REQ-AUTH-004] Enqueues a confirmation mail for the current unconfirmed user.
      def create
        skip_authorization
        EmailConfirmationService.enqueue_confirmation!(current_user)
        render json: { message: I18n.t("email_confirmation.resend.sent") }, status: :ok
      end
    end
  end
end
