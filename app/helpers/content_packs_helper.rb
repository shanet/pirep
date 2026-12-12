module ContentPacksHelper
  include ApplicationHelper

  def airport_icon(airport)
    return ContentPacksCreator.airport_icon(airport)
  end

  def content_pack_icons
    return ContentPacksCreator.icons
  end

  def content_pack_versioned_url(content_pack_id)
    # Serve the content pack from the CDN if it's configured (content packs are uploaded to S3 when created)
    # The version is part of the filename so each new content pack has a new URL and bypasses the CDN's cache
    if Rails.configuration.action_controller.asset_host.present?
      key = ContentPacksCreator.cdn_key_for_content_pack(content_pack_id)
      return "#{Rails.configuration.action_controller.asset_host}/#{key.split('/').map {|part| ERB::Util.url_encode(part)}.join('/')}" if key
    end

    return content_pack_path(content_pack_id, version: File.basename(ContentPacksCreator.path_for_content_pack(content_pack_id) || '').split('_').last)
  end
end
