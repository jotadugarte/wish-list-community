# frozen_string_literal: true

# Shared Hotwire view helpers. Traceability: [REQ-ARCH-001]
module ApplicationHelper
  AMANEE_APPEARANCES = %w[light dark].freeze

  # [REQ-ARCH-001] Pre-condition: appearance is light|dark.
  # Post-condition: returns an inline style attribute for AMANEE CSS variables.
  def amanee_theme_style(appearance: "light")
    key = appearance.to_s
    raise ArgumentError, "Pre-condition failed: unknown AMANEE appearance" unless AMANEE_APPEARANCES.include?(key)

    catalog = SharedDesignTokens.load
    variables = catalog.css_variables(palette_id: catalog.default_palette_id, appearance: key)
    style = variables.map { |name, value| "#{name}:#{value}" }.join(";")
    raise "Post-condition failed: AMANEE theme style blank" if style.empty?

    style
  end

  # [REQ-ARCH-001] [REQ-ADM-001] O3 — product AMANEE surfaces stay light; admin guide may preview dark.
  def amanee_appearance
    appearance = content_for?(:amanee_appearance) ? content_for(:amanee_appearance).to_s : "light"
    admin_preview = respond_to?(:controller) &&
                    controller.respond_to?(:controller_path) &&
                    controller.controller_path.to_s.start_with?("admin")
    return "light" unless admin_preview

    AMANEE_APPEARANCES.include?(appearance) ? appearance : "light"
  end

  # [REQ-ARCH-001] O9A — load Fredoka + Plus Jakarta Sans with system fallback.
  def amanee_webfont_link_tag
    families = SharedDesignTokens.load.typography_families
    query = [
      "family=#{ERB::Util.url_encode(families.fetch("heading"))}:wght@500;600;700",
      "family=#{ERB::Util.url_encode(families.fetch("body"))}:wght@400;500;600;700",
      "display=swap"
    ].join("&")
    tag.link(
      rel: "stylesheet",
      href: "https://fonts.googleapis.com/css2?#{query}",
      data: { turbo_track: "reload" }
    )
  end

  # [REQ-ARCH-001] O9A — brand typeface CSS variables for layouts.
  def amanee_typography_style
    variables = SharedDesignTokens.load.typography_css_variables
    style = variables.map { |name, value| "#{name}:#{value}" }.join(";")
    raise "Post-condition failed: AMANEE typography style blank" if style.empty?

    style
  end
end
