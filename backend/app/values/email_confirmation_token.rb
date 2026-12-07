# frozen_string_literal: true

# Opaque signed/expiring confirmation token for the web redeem link (O4A).
# Traceability: [REQ-AUTH-004]
class EmailConfirmationToken
  PURPOSE = "email_confirmation"
  EXPIRES_IN = 48.hours
  VERIFIER_NAME = "email_confirmation"

  # [REQ-AUTH-004] Issues a signed token for a persisted user. Never log the raw token.
  def self.issue_for!(user)
    raise ArgumentError, "Pre-condition failed: user must be persisted" unless user&.persisted?

    token = verifier.generate(
      { "user_id" => user.id, "purpose" => PURPOSE },
      expires_in: EXPIRES_IN
    )
    raise "Post-condition failed: token blank" if token.blank?

    token
  end

  # [REQ-AUTH-004] Verifies a raw token and returns the user_id. Raises on invalid/expired.
  def self.verify!(raw_token)
    cleaned = raw_token.to_s.strip
    raise ArgumentError, "Pre-condition failed: token blank" if cleaned.empty?

    payload = verifier.verify(cleaned, purpose: nil)
    raise ArgumentError, "Pre-condition failed: purpose mismatch" unless payload.is_a?(Hash)
    raise ArgumentError, "Pre-condition failed: purpose mismatch" unless payload["purpose"] == PURPOSE

    user_id = payload["user_id"].to_i
    raise ArgumentError, "Pre-condition failed: user_id invalid" if user_id <= 0

    user_id
  end

  def self.verifier
    Rails.application.message_verifier(VERIFIER_NAME)
  end
  private_class_method :verifier
end
