# frozen_string_literal: true

# Visual fallback for the home/account avatar when no profile photo is attached (O5A).
# Traceability: [REQ-USER-005]
class ProfileInitials
  MAX_LETTERS = 2

  attr_reader :value

  # [REQ-USER-005] Pre: user responds to username. Post: 1..2 uppercase letters.
  def self.for(user)
    raise ArgumentError, "Pre-condition failed: user required" if user.nil?

    raw = user.username.to_s.strip
    raise ArgumentError, "Pre-condition failed: username blank" if raw.empty?

    parts = raw.split(/[^[:alnum:]]+/).reject(&:empty?).first(MAX_LETTERS)
    letters = if parts.size >= 2
                parts.map { |part| part[0] }.join
    else
                raw.gsub(/[^[:alnum:]]/, "")[0, 1]
    end
    value = letters.to_s.upcase
    raise "Post-condition failed: initials blank" if value.empty?

    new(value)
  end

  def initialize(value)
    @value = value.freeze
  end
end
