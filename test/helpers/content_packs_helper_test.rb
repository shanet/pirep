require 'test_helper'

class ContentPacksHelperTest < ActionView::TestCase
  include ContentPacksHelper

  setup do
    FileUtils.mkdir_p(ContentPacksCreator.directory)
    File.write(File.join(ContentPacksCreator.directory, 'pirep_golfing_2026-08-01T00:01:03Z.zip'), 'content pack contents')
  end

  test 'content pack versioned URL' do
    assert_equal content_pack_path(:golfing, version: '2026-08-01T00:01:03Z.zip'), content_pack_versioned_url(:golfing), 'Unexpected content pack URL without CDN'

    Rails.configuration.action_controller.asset_host = 'https://cdn.example.com'
    Rails.configuration.cdn_content_path = 'content'

    assert_equal 'https://cdn.example.com/content/content_packs/pirep_golfing_2026-08-01T00%3A01%3A03Z.zip', content_pack_versioned_url(:golfing), 'Unexpected content pack URL with CDN'
  ensure
    Rails.configuration.action_controller.asset_host = nil
    Rails.configuration.cdn_content_path = nil
  end
end
