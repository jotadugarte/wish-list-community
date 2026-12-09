# frozen_string_literal: true

# Folds optional Tienda/store_name into item specifications (no store column).
# Traceability: [REQ-ITEM-006]
class ItemStoreName
  # [REQ-ITEM-006] Pre: specs/store are strings or nil.
  # Post: specs with at most one current store line, or store lines stripped when blank.
  def self.merge_into_specifications(specs:, store_name:)
    store = store_name.to_s.strip
    cleaned = strip_lines(specs)
    return cleaned.presence if store.blank?

    store_line = "#{I18n.t("member.items.store")}: #{store}"
    cleaned.blank? ? store_line : "#{store_line}\n#{cleaned}"
  end

  def self.strip_lines(specs)
    labels = %i[es en].map { |locale| I18n.t("member.items.store", locale: locale) }
    specs.to_s.each_line.map(&:rstrip).reject { |line|
      labels.any? { |label| line.match?(/\A#{Regexp.escape(label)}:\s*/i) }
    }.join("\n").strip
  end

  def self.extract(specs)
    text = specs.to_s
    %i[es en].each do |locale|
      label = I18n.t("member.items.store", locale: locale)
      text.each_line do |line|
        match = line.strip.match(/\A#{Regexp.escape(label)}:\s*(.+)\z/i)
        return match[1].strip if match
      end
    end
    nil
  end
end
