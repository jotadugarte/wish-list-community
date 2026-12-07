# frozen_string_literal: true

# Sends signup / resend email confirmation links (web redeem path, O4A).
# Traceability: [REQ-AUTH-004]
class EmailConfirmationMailer < ApplicationMailer
  # [REQ-AUTH-004] Delivers the confirmation link. Token is only used to build the URL — never logged.
  def confirmation_email(user_id, raw_token)
    @user = User.find(user_id)
    @confirm_url = email_confirmation_url(token: raw_token)
    I18n.with_locale(@user.locale.presence || I18n.default_locale) do
      mail(
        to: @user.email_address,
        subject: I18n.t("email_confirmation.mailer.subject")
      )
    end
  end
end
