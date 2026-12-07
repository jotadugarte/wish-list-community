# frozen_string_literal: true

module Member
  # Authenticated Hotwire shell for member surfaces (phone parity O12A/O2B).
  # Traceability: [REQ-AUTH-001], [REQ-WISH-001]
  class BaseController < ApplicationController
    include WebAuthentication
    include Pundit::Authorization

    layout "member"
    before_action :require_member_login!
    after_action :verify_authorized
    after_action :verify_policy_scoped, if: -> { action_name == "index" }
    rescue_from Pundit::NotAuthorizedError, with: :hide_member_resource

    private

    # [REQ-AUTH-001] Guests are sent to web login before member pages.
    def require_member_login!
      return if logged_in?

      skip_authorization
      redirect_to new_session_path
    end

    # [REQ-BLOCK-001] [REQ-AUTH-004] Hide unauthorized resources; soft social lock flashes confirm copy.
    def hide_member_resource(exception = nil)
      skip_authorization
      if email_confirmation_gate_denial?(exception)
        return redirect_to member_wishlists_path,
                           alert: I18n.t("member.errors.email_unconfirmed"),
                           status: :see_other
      end

      redirect_to member_wishlists_path, alert: I18n.t("member.errors.not_found"), status: :see_other
    end

    def email_confirmation_gate_denial?(exception)
      return false if current_user.nil? || SocialAccessGate.allows_social?(current_user)
      return false if exception.nil?

      policy = exception.policy
      query = exception.query.to_s
      case policy
      when UserPolicy then query == "search?"
      when FriendshipPolicy then %w[index? create? update?].include?(query)
      when ActivityPolicy then true
      when GroupCoGiftPolicy then %w[create? invite?].include?(query)
      else false
      end
    end
  end
end
