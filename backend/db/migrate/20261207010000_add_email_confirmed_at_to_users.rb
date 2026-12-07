# frozen_string_literal: true

# Adds email confirmation timestamp. O3A: existing kept users are treated as
# already confirmed; new signups stay nil until they redeem the link.
# Traceability: [REQ-AUTH-004]
class AddEmailConfirmedAtToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :email_confirmed_at, :datetime
    add_index :users, :email_confirmed_at

    # O3A backfill — only kept (non-discarded) accounts that already existed.
    execute <<~SQL.squish
      UPDATE users
      SET email_confirmed_at = COALESCE(created_at, CURRENT_TIMESTAMP)
      WHERE email_confirmed_at IS NULL
        AND discarded_at IS NULL
    SQL
  end

  def down
    remove_index :users, :email_confirmed_at
    remove_column :users, :email_confirmed_at
  end
end
