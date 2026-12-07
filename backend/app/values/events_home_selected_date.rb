# frozen_string_literal: true

# Parses the events-home `date` query param (shared by Hotwire + API).
# Traceability: [REQ-WISH-007]
class EventsHomeSelectedDate
  # [REQ-WISH-007] Blank or invalid ISO dates fall back to today.
  def self.parse(raw, fallback: Time.zone.today)
    return fallback if raw.blank?

    Date.iso8601(raw.to_s)
  rescue ArgumentError
    fallback
  end
end
