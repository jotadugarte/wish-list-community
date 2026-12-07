# frozen_string_literal: true

module Member
  # Hotwire visible-path resend for email confirmation (O5A).
  # Traceability: [REQ-AUTH-004]
  class EmailConfirmationsController < BaseController
    rate_limit to: 5, within: 3.minutes, only: :create, name: "member_email_confirmation_resend",
               by: -> { current_user&.id || request.remote_ip },
               with: -> {
                 redirect_back fallback_location: member_settings_path,
                               alert: I18n.t("api.v1.errors.rate_limited"),
                               status: :see_other
               }

    # [REQ-AUTH-004] Enqueues confirmation mail and returns to settings with flash.
    def create
      skip_authorization
      EmailConfirmationService.enqueue_confirmation!(current_user)
      redirect_back fallback_location: member_settings_path,
                    notice: I18n.t("email_confirmation.resend.sent"),
                    status: :see_other
    end
  end
end
