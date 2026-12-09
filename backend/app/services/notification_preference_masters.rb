# frozen_string_literal: true

# Maps three UX masters (push/email/reminders) onto per-event channel prefs.
# Traceability: [REQ-NOTIF-001]
class NotificationPreferenceMasters
  MASTER_TO_CHANNEL = {
    "push" => "push",
    "email" => "email",
    "reminders" => "in_app"
  }.freeze

  # [REQ-NOTIF-001] Pre: pref responds to enabled_channels_for.
  # Post: hash with push/email/reminders booleans.
  def self.snapshot(pref)
    raise ArgumentError, "Pre-condition failed: pref required" if pref.nil?

    MASTER_TO_CHANNEL.transform_values do |channel|
      master_on?(pref, channel)
    end
  end

  # [REQ-NOTIF-001] Apply one or more masters onto a channels hash without wiping
  # channels that were not mentioned in the masters payload.
  def self.apply(channels:, masters:)
    raise ArgumentError, "Pre-condition failed: channels must be Hash" unless channels.is_a?(Hash)

    masters_hash = if masters.is_a?(ActionController::Parameters)
      masters.to_unsafe_h
    elsif masters.is_a?(Hash)
      masters
    else
      raise ArgumentError, "Pre-condition failed: masters must be Hash"
    end

    next_channels = channels.deep_dup
    masters_hash.each do |master_key, raw_enabled|
      channel = MASTER_TO_CHANNEL[master_key.to_s]
      next if channel.nil?

      enabled = ActiveModel::Type::Boolean.new.cast(raw_enabled) == true
      NotificationPreference::DEFAULT_EVENTS.first(80).each do |event_key|
        event = next_channels[event_key] || next_channels[event_key.to_s] || default_event_channels
        event = event.stringify_keys if event.respond_to?(:stringify_keys)
        event = event.merge(channel => enabled)
        next_channels[event_key.to_s] = NotificationPreference::CHANNELS.index_with do |c|
          ActiveModel::Type::Boolean.new.cast(event[c]) == true
        end
      end
    end
    next_channels
  end

  def self.master_on?(pref, channel)
    NotificationPreference::DEFAULT_EVENTS.first(80).all? do |event_key|
      pref.enabled_channels_for(event_key)[channel] == true
    end
  end
  private_class_method :master_on?

  def self.default_event_channels
    NotificationPreference::CHANNELS.index_with { true }
  end
  private_class_method :default_event_channels
end
