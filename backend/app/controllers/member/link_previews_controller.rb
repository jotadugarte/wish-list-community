# frozen_string_literal: true

module Member
  # Hotwire cookie-session OpenGraph preview (parity with /api/v1/link_previews).
  # Traceability: [REQ-ITEM-006]
  class LinkPreviewsController < BaseController
    skip_after_action :verify_policy_scoped
    rate_limit to: 30, within: 3.minutes, only: :create, with: -> {
      render json: { error: I18n.t("api.v1.errors.unauthorized") }, status: :too_many_requests
    }

    # [REQ-ITEM-006] POST /app/link_previews { url } → best-effort preview JSON (no persist).
    def create
      authorize :link_preview, :create?
      url = params.require(:url)
      preview = OpenGraphPreview.fetch(url)
      render json: preview, status: :ok
    rescue ArgumentError, ActionController::ParameterMissing
      render json: { errors: [ I18n.t("api.v1.errors.invalid_url") ] }, status: :unprocessable_content
    end
  end
end
