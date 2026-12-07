# frozen_string_literal: true

# Reads the monorepo DesignTokens file shared by Admin Hotwire and Flutter.
# Traceability: [REQ-ARCH-001]
class SharedDesignTokens
  MAX_PALETTES = 20
  MAX_COLOR_ROLES = 10
  MAX_PASTEL_SURFACES = 4
  PASTEL_SURFACE_KEYS = %w[cream rose lavender mint].freeze
  APPEARANCES = %w[light dark].freeze
  ROLE_TO_CSS = {
    "bg" => "--c-bg",
    "surface" => "--c-surface",
    "text" => "--c-text",
    "muted" => "--c-muted",
    "primary" => "--c-primary",
    "primaryFg" => "--c-primary-fg",
    "accent" => "--c-accent",
    "accentBg" => "--c-accent-bg",
    "border" => "--c-border",
    "specBg" => "--c-spec-bg"
  }.freeze
  PASTEL_TO_CSS = {
    "cream" => "--c-pastel-cream",
    "rose" => "--c-pastel-rose",
    "lavender" => "--c-pastel-lavender",
    "mint" => "--c-pastel-mint"
  }.freeze
  DEFAULT_PATH = File.expand_path("../../../design/design_tokens.json", __dir__)

  attr_reader :version

  # [REQ-ARCH-001] Pre-condition: the shared JSON file exists.
  # Post-condition: catalog version is present.
  def self.load(path = DEFAULT_PATH)
    raise ArgumentError, "Pre-condition failed: design tokens file missing" unless File.file?(path)

    catalog = new(JSON.parse(File.read(path)))
    raise "Post-condition failed: version blank" if catalog.version.to_s.empty?

    catalog
  end

  # [REQ-ARCH-001] Pre-condition: payload includes a version and palettes.
  # Post-condition: palette catalog is not empty.
  def initialize(raw)
    raise ArgumentError, "Pre-condition failed: version missing" if raw["version"].to_s.empty?

    @version = raw["version"].to_s.freeze
    @defaults = raw.fetch("defaults")
    @palettes = raw.fetch("palettes")
    @pastel_surfaces = raw.fetch("pastel_surfaces")
    @typographies = raw.fetch("typographies")
    raise "Post-condition failed: palette catalog empty" if @palettes.empty?
    raise "Post-condition failed: pastel surface bound exceeded" if @pastel_surfaces.size > MAX_PASTEL_SURFACES
  end

  def default_palette_id
    @defaults.fetch("palette_id")
  end

  def default_typography_id
    @defaults.fetch("typography_id")
  end

  # [REQ-ARCH-001] Pre-condition: typography_id exists in catalog.
  # Post-condition: returns heading and body family names from DesignTokens.
  def typography_families(typography_id: default_typography_id)
    raise ArgumentError, "Pre-condition failed: typography missing" unless @typographies.key?(typography_id.to_s)

    entry = @typographies.fetch(typography_id.to_s)
    heading = entry.fetch("heading").to_s
    body = entry.fetch("body").to_s
    raise "Post-condition failed: typography families blank" if heading.empty? || body.empty?

    { "heading" => heading, "body" => body }.freeze
  end

  # [REQ-ARCH-001] Post-condition: brand type CSS variables for layouts (O9A).
  def typography_css_variables(typography_id: default_typography_id)
    families = typography_families(typography_id: typography_id)
    {
      "--font-heading" => %("#{families.fetch("heading")}", system-ui, sans-serif),
      "--font-body" => %("#{families.fetch("body")}", system-ui, sans-serif)
    }.freeze
  end


  def default_icon_style_id
    @defaults.fetch("icon_style_id")
  end

  def default_nav_structure_id
    @defaults.fetch("nav_structure_id")
  end

  def app_name
    @defaults.fetch("app_name")
  end

  # [REQ-ARCH-001] Pre-condition: locale is es or en.
  # Post-condition: returns the AMANEE first-page chrome labels (3 tabs).
  def nav_labels(locale: "es")
    key = %w[es en].include?(locale.to_s) ? locale.to_s : "es"
    labels = @defaults.fetch("nav_labels").fetch(key)
    raise "Post-condition failed: nav label count must be 3" unless labels.size == 3

    labels
  end

  # [REQ-ARCH-001] Pre-condition: pastel key is one of the AMANEE card surfaces.
  # Post-condition: returns a 6-digit hex color.
  def pastel_hex(name)
    raise ArgumentError, "Pre-condition failed: unknown pastel surface" unless PASTEL_SURFACE_KEYS.include?(name)

    value = @pastel_surfaces.fetch(name)
    raise "Post-condition failed: hex missing" unless value.match?(/\A#[0-9A-F]{6}\z/)

    value
  end

  # [REQ-ARCH-001] Pre-condition: appearance and role are known.
  # Post-condition: returns a 6-digit hex color.
  def hex(palette_id:, appearance:, role:)
    raise ArgumentError, "Pre-condition failed: unknown appearance" unless APPEARANCES.include?(appearance)
    raise ArgumentError, "Pre-condition failed: unknown role" unless ROLE_TO_CSS.key?(role)

    value = @palettes.fetch(palette_id).fetch(appearance).fetch(role)
    raise "Post-condition failed: hex missing" unless value.match?(/\A#[0-9A-F]{6}\z/)

    value
  end

  # [REQ-ARCH-001] Post-condition: palette count stays within the studio bound.
  def palette_ids
    ids = @palettes.keys.sort
    raise "Post-condition failed: palette bound exceeded" if ids.size > MAX_PALETTES

    ids
  end

  # [REQ-ARCH-001] Post-condition: one CSS variable per color role, never more.
  def css_variables(palette_id:, appearance:)
    variables = {}
    ROLE_TO_CSS.each do |role, css_name|
      variables[css_name] = hex(palette_id: palette_id, appearance: appearance, role: role)
    end
    PASTEL_TO_CSS.each do |name, css_name|
      variables[css_name] = pastel_hex(name)
    end
    raise "Post-condition failed: css variable bound exceeded" if variables.size > (MAX_COLOR_ROLES + MAX_PASTEL_SURFACES)

    variables
  end
end
