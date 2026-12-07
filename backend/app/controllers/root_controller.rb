# frozen_string_literal: true

# App entry at `/` — guests login, members land on events home (O9A/O8A).
# Health remains on `/up`. Traceability: [REQ-ARCH-001]
class RootController < ApplicationController
  include WebAuthentication

  # [REQ-ARCH-001] O9A: route `/` into the Hotwire app; never the green health page.
  def show
    if logged_in?
      redirect_to member_root_path
    else
      redirect_to new_session_path
    end
  end
end
