# frozen_string_literal: true

# [REQ-ACT-006] Join/create opt-out for activity received-gift tip (default tip ON).
class AddHideReceivedGiftTipToActivityParticipants < ActiveRecord::Migration[8.1]
  def change
    add_column :activity_participants, :hide_received_gift_tip, :boolean, null: false, default: false
  end
end
