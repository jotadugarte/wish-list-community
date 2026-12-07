# frozen_string_literal: true

# Server authority for soft social lock until email confirmation (O1C / O2A).
# Clients never sole-check this gate.
# Traceability: [REQ-AUTH-004]
class SocialAccessGate
  ERROR_KEY = "email_unconfirmed"

  HOME_ACTIONS = %i[own_wishlists own_items profile settings block report].freeze
  SOCIAL_ACTIONS = %i[search friendships activities co_gift].freeze

  # [REQ-AUTH-004] True when the user may use social features (search / friends / activities).
  def self.allows_social?(user)
    user.present? && !user.discarded? && user.email_confirmed?
  end

  # [REQ-AUTH-004] Action matrix: home + safety allowed while unconfirmed; social denied.
  def self.allows?(user, action)
    key = action.to_sym
    raise ArgumentError, "Pre-condition failed: unknown action #{action}" unless known_action?(key)
    return false if user.nil? || user.discarded?
    return true if HOME_ACTIONS.include?(key)

    allows_social?(user)
  end

  def self.known_action?(key)
    HOME_ACTIONS.include?(key) || SOCIAL_ACTIONS.include?(key)
  end
  private_class_method :known_action?
end
