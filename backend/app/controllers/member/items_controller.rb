# frozen_string_literal: true

module Member
  # Hotwire item CRUD + multipart images (server libvips still mandatory).
  # Traceability: [REQ-ITEM-001], [REQ-ITEM-002] O5A
  class ItemsController < BaseController
    rate_limit to: 20, within: 3.minutes, only: %i[create update destroy],
               name: "member_items_write",
               by: -> { current_user&.id || request.remote_ip },
               with: -> {
                 redirect_back fallback_location: member_wishlists_path,
                               alert: I18n.t("api.v1.errors.rate_limited"),
                               status: :see_other
               }

    MAX_LINKS = 20
    helper_method :store_name_field_value

    def new
      @wishlist = find_personal_wishlist_kept!
      authorize @wishlist, :create?, policy_class: ItemPolicy
      @item = @wishlist.items.new
    end

    def create
      @wishlist = find_personal_wishlist_kept!
      authorize @wishlist, :create?, policy_class: ItemPolicy
      begin
        attrs = item_attrs
      rescue ArgumentError
        @item = build_item_for_form_errors
        flash.now[:alert] = I18n.t("member.items.invalid")
        render :new, status: :unprocessable_content
        return
      end

      @item = @wishlist.items.new(attrs)
      Item.transaction do
        @item.save!
        replace_links!(@item)
        attach_uploaded_images!(@item)
        apply_confirmed_preview!(@item)
      end
      redirect_to member_wishlist_path(@wishlist), notice: I18n.t("member.items.created"), status: :see_other
    rescue ArgumentError, ActiveRecord::RecordInvalid, ImageProcessing::Error, Vips::Error => e
      @item = e.record if e.is_a?(ActiveRecord::RecordInvalid)
      @item = build_item_for_form_errors if @item.nil?
      @item.valid? if @item.errors.empty?
      flash.now[:alert] = I18n.t("member.items.invalid")
      render :new, status: :unprocessable_content
    end

    def edit
      @item = find_personal_item_kept!
      authorize @item, :update?
      @wishlist = @item.wishlist
    end

    def update
      @item = find_personal_item_kept!
      authorize @item, :update?
      @wishlist = @item.wishlist
      begin
        attrs = item_attrs
      rescue ArgumentError
        apply_submitted_fields_for_errors!(@item)
        flash.now[:alert] = I18n.t("member.items.invalid")
        render :edit, status: :unprocessable_content
        return
      end

      Item.transaction do
        @item.update!(attrs) if attrs.present?
        replace_links!(@item) if links_submitted?
        attach_uploaded_images!(@item)
        apply_confirmed_preview!(@item)
      end
      redirect_to member_wishlist_path(@wishlist), notice: I18n.t("member.items.updated"), status: :see_other
    rescue ArgumentError, ActiveRecord::RecordInvalid, ImageProcessing::Error, Vips::Error => e
      @item = e.record if e.is_a?(ActiveRecord::RecordInvalid)
      apply_submitted_fields_for_errors!(@item) if e.is_a?(ArgumentError)
      @item.valid? if @item.errors.empty?
      flash.now[:alert] = I18n.t("member.items.invalid")
      render :edit, status: :unprocessable_content
    end

    def destroy
      @item = find_personal_item_kept!
      authorize @item, :destroy?
      wishlist = @item.wishlist
      @item.soft_delete!(actor: current_user)
      redirect_to member_wishlist_path(wishlist), notice: I18n.t("member.items.deleted"), status: :see_other
    end

    private

    # [REQ-ACT-001] FC1A: activity-scoped items stay on activity board routes.
    def find_personal_wishlist_kept!
      current_user.wishlists.personal.kept.find(params[:wishlist_id])
    end

    def find_personal_item_kept!
      item = Item.kept.find(params[:id])
      raise ActiveRecord::RecordNotFound if item.wishlist.activity_scoped?

      item
    end

    def item_attrs
      permitted = params.fetch(:item, ActionController::Parameters.new).permit(
        :title, :specifications, :priority, :price_cents, :currency
      )
      attrs = {}
      permitted.each do |key, value|
        name = key.to_s
        if %w[specifications price_cents currency].include?(name)
          attrs[name] = blank_to_nil_field(name, value)
        elsif value.present?
          attrs[name] = value
        end
      end
      merge_store_name_into_specifications!(attrs)
      attrs
    end

    # Nullable pair/spec fields: blank clears so edit can unset currency/price.
    def blank_to_nil_field(name, value)
      return nil if value.nil? || value == ""
      if name == "price_cents"
        parsed = Integer(value, exception: false)
        raise ArgumentError, I18n.t("member.items.invalid") if parsed.nil?

        return parsed
      end

      value
    end

    # [REQ-ITEM-006] Persist Tienda into specifications (replace prior store lines).
    def merge_store_name_into_specifications!(attrs)
      store = params[:store_name].to_s.strip
      return if store.blank?

      store_line = "#{I18n.t('member.items.store')}: #{store}"
      specs = if attrs.key?("specifications")
        attrs["specifications"].to_s
      else
        @item&.specifications.to_s
      end
      cleaned = strip_store_lines(specs)
      attrs["specifications"] = cleaned.blank? ? store_line : "#{store_line}\n#{cleaned}"
    end

    def strip_store_lines(specs)
      labels = %i[es en].map { |locale| I18n.t("member.items.store", locale: locale) }
      specs.to_s.each_line.map(&:rstrip).reject { |line|
        labels.any? { |label| line.match?(/\A#{Regexp.escape(label)}:\s*/i) }
      }.join("\n").strip
    end

    # Rebind Tienda after failed save / on edit without re-calling item_attrs.
    def store_name_field_value
      params[:store_name].presence || extract_store_name(@item&.specifications)
    end

    def extract_store_name(specs)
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

    # Safe form rebuild after ArgumentError — never re-enters item_attrs.
    def build_item_for_form_errors
      item = @wishlist.items.new
      apply_submitted_fields_for_errors!(item)
      item
    end

    def apply_submitted_fields_for_errors!(item)
      raw = params.fetch(:item, ActionController::Parameters.new).permit(
        :title, :specifications, :priority, :price_cents, :currency
      )
      item.title = raw[:title] if raw[:title].present?
      item.priority = raw[:priority] if raw[:priority].present?
      item.currency = raw[:currency].presence
      item.specifications = raw[:specifications].presence
      if raw[:price_cents].present?
        parsed = Integer(raw[:price_cents], exception: false)
        item.price_cents = parsed if parsed
      end
      store = params[:store_name].to_s.strip
      return if store.blank?

      store_line = "#{I18n.t('member.items.store')}: #{store}"
      cleaned = strip_store_lines(item.specifications)
      item.specifications = cleaned.blank? ? store_line : "#{store_line}\n#{cleaned}"
    end

    def links_submitted?
      item_params = params[:item]
      return false if item_params.nil?

      item_params.key?(:links) || item_params.key?("links") ||
        item_params.key?(:links_text) || item_params.key?("links_text")
    end

    def replace_links!(item)
      links = submitted_link_urls.first(MAX_LINKS)
      item.item_links.destroy_all
      links.each_with_index do |url, index|
        next if url.blank?

        item.item_links.create!(url: url, position: index)
      end
    end

    def submitted_link_urls
      text = params.dig(:item, :links_text)
      if text.present?
        return text.to_s.split(/\r?\n/).map(&:strip).reject(&:blank?)
      end

      Array(params.dig(:item, :links)).map { |url| url.to_s.strip }.reject(&:blank?)
    end

    def attach_uploaded_images!(item)
      files = Array(params[:images]).first(Item::MAX_IMAGES)
      files.each do |file|
        next if file.blank?

        ItemImageProcessor.attach!(item: item, io: file.tempfile, filename: file.original_filename)
      end
    rescue ArgumentError
      raise
    rescue ImageProcessing::Error, Vips::Error
      raise ArgumentError, I18n.t("member.items.invalid")
    end

    # [REQ-ITEM-006] Attach OG image from confirmed link preview (parity with API).
    def apply_confirmed_preview!(item)
      preview = params[:confirmed_preview]
      return if preview.blank?

      image_url = preview[:image_url].presence || preview["image_url"].presence
      return if image_url.blank?

      bytes = OpenGraphPreview.download_bytes(image_url)
      return if bytes.blank?

      ItemImageProcessor.attach!(item: item, io: StringIO.new(bytes), filename: "preview.bin")
    rescue ArgumentError
      raise
    rescue ImageProcessing::Error, Vips::Error
      raise ArgumentError, I18n.t("member.items.invalid")
    end
  end
end
