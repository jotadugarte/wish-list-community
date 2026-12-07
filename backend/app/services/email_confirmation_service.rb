# frozen_string_literal: true

# Enqueues confirmation mail and redeems signed web tokens (O4A / O5A / O6A).
# Traceability: [REQ-AUTH-004]
class EmailConfirmationService
  # [REQ-AUTH-004] Enqueues confirmation mail for an unconfirmed persisted user.
  def self.enqueue_confirmation!(user)
    raise ArgumentError, "Pre-condition failed: user must be persisted" unless user&.persisted?
    return false if user.email_confirmed?

    token = EmailConfirmationToken.issue_for!(user)
    EmailConfirmationMailer.confirmation_email(user.id, token).deliver_later
    true
  end

  # [REQ-AUTH-004] Redeems a confirmation token. Returns :confirmed, :already_confirmed, or :invalid.
  def self.redeem!(raw_token)
    user_id = EmailConfirmationToken.verify!(raw_token)
    user = User.kept.find_by(id: user_id)
    return :invalid if user.nil?
    return :already_confirmed if user.email_confirmed?

    user.update!(email_confirmed_at: Time.current)
    raise "Post-condition failed: user must be confirmed" unless user.email_confirmed?

    :confirmed
  rescue ArgumentError, ActiveSupport::MessageVerifier::InvalidSignature
    :invalid
  end
end
