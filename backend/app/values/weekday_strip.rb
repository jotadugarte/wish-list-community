# frozen_string_literal: true

# Mon-first 7-day strip for the events home (O13/O14A/O15A, R1/FC7).
# Traceability: [REQ-WISH-007]
class WeekdayStrip
  DAY_COUNT = 7

  attr_reader :dates, :selected_date

  # [REQ-WISH-007] Pre-condition: selected_date is a Date.
  # Post-condition: exactly 7 Mon→Sun dates for the selected week.
  def self.for_date(selected_date)
    raise ArgumentError, "Pre-condition failed: selected_date required" unless selected_date.is_a?(Date)

    monday = selected_date - ((selected_date.cwday - 1) % 7)
    dates = (0...DAY_COUNT).map { |offset| monday + offset }
    strip = new(dates: dates, selected_date: selected_date)
    raise "Post-condition failed: strip must have 7 days" unless strip.dates.size == DAY_COUNT
    raise "Post-condition failed: week must start Monday" unless strip.dates.first.monday?

    strip
  end

  def initialize(dates:, selected_date:)
    @dates = dates.freeze
    @selected_date = selected_date
  end

  def labels_es
    locale_labels(:es)
  end

  def labels_en
    locale_labels(:en)
  end

  def labels(locale: :es)
    locale.to_s.start_with?("en") ? labels_en : labels_es
  end

  private

  def locale_labels(locale)
    labels = Array(I18n.t("member.home.weekday_abbreviations", locale: locale))
    raise "Post-condition failed: weekday abbreviations must be 7" unless labels.size == DAY_COUNT

    labels
  end
end
