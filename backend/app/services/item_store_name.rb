# frozen_string_literal: true

# Folds optional Tienda/store_name into item specifications (no store column).
# Traceability: [REQ-ITEM-006]
class ItemStoreName
  MAX_SPEC_LINES = 40

  # [REQ-ITEM-006] Pre: specs string/nil; store_name is StoreName, String, or nil.
  # Post: specs with at most one current store line, or store lines stripped when blank.
  def self.merge_into_specifications(specs:, store_name:)
    store = coerce_store(store_name)
    cleaned = strip_lines(specs)
    return cleaned.presence if store.nil?

    store_line = "#{I18n.t("member.items.store")}: #{store.value}"
    cleaned.blank? ? store_line : "#{store_line}\n#{cleaned}"
  end

  def self.strip_lines(specs)
    labels = %i[es en].map { |locale| I18n.t("member.items.store", locale: locale) }
    bounded_lines(specs).map(&:rstrip).reject { |line|
      labels.any? { |label| line.match?(/\A#{Regexp.escape(label)}:\s*/i) }
    }.join("\n").strip
  end

  def self.extract(specs)
    %i[es en].each do |locale|
      label = I18n.t("member.items.store", locale: locale)
      bounded_lines(specs).each do |line|
        match = line.strip.match(/\A#{Regexp.escape(label)}:\s*(.+)\z/i)
        return match[1].strip if match
      end
    end
    nil
  end

  def self.coerce_store(raw)
    return raw if raw.is_a?(StoreName)

    StoreName.try(raw)
  end
  private_class_method :coerce_store

  def self.bounded_lines(specs)
    specs.to_s.each_line.first(MAX_SPEC_LINES)
  end
  private_class_method :bounded_lines
end
