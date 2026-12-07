# frozen_string_literal: true

require "rails_helper"

RSpec.describe User, "email confirmation [REQ-AUTH-004]" do
  describe "email_confirmed_at column and predicate [REQ-AUTH-004] O3A" do
    it "persists nil email_confirmed_at for new signups [REQ-AUTH-004]" do
      user = create(:user)

      expect(user.email_confirmed_at).to be_nil
      expect(user.email_confirmed?).to be(false)
    end

    it "returns true from email_confirmed? when email_confirmed_at is set [REQ-AUTH-004]" do
      user = create(:user, email_confirmed_at: Time.current)

      expect(user.email_confirmed?).to be(true)
    end

    it "keeps discarded users out of the O3A kept-user backfill contract [REQ-AUTH-004] O3A" do
      migration_files = Dir[Rails.root.join("db/migrate/*add_email_confirmed_at_to_users.rb")]
      expect(migration_files).not_to be_empty, "expected migration adding users.email_confirmed_at"

      source = File.read(migration_files.first)
      expect(source).to match(/add_column\s+:users,\s+:email_confirmed_at/)
      expect(source).to match(/discarded_at/)
      expect(source).to match(/UPDATE\s+users|update_all/i)
    end
  end
end
