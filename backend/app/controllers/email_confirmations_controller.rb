# frozen_string_literal: true

# Public web redeem path for email confirmation tokens (O4A / O7A).
# Traceability: [REQ-AUTH-004]
class EmailConfirmationsController < ApplicationController
  # [REQ-AUTH-004] Redeems the signed token and shows a short success or friendly failure page.
  def show
    @result = EmailConfirmationService.redeem!(params[:token])
    render :show, status: (@result == :invalid ? :unprocessable_content : :ok)
  end
end
