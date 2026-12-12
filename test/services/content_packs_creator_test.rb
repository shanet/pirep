require 'test_helper'

class ContentPacksCreatorTest < ActiveSupport::TestCase
  test 'valid content pack?' do
    assert ContentPacksCreator.content_pack?(ContentPacksCreator::CONTENT_PACKS.keys.first), 'Reported valid content pack as invalid'
    assert_not ContentPacksCreator.content_pack?(:foobar), 'Reported invalid content pack as valid'
  end

  test 'icon for airport' do
    assert_equal :lodging, ContentPacksCreator.airport_icon(create(:airport, tags: [create(:tag, name: :lodging)])), 'Unexpected airport icon for lodging tag'
    assert_equal :all_airports, ContentPacksCreator.airport_icon(create(:airport, tags: [create(:tag, name: :museum)])), 'Unexpected airport icon for museum tag'
  end

  test 'uploads content packs to S3 and deletes old versions' do
    path = File.join(ContentPacksCreator.directory, 'pirep_golfing_new.zip')
    FileUtils.mkdir_p(ContentPacksCreator.directory)
    File.write(path, 'content pack contents')
    Rails.configuration.cdn_content_path = 'content'

    s3 = Aws::S3::Client.new(stub_responses: {
      list_objects_v2: {contents: [{key: 'content/content_packs/pirep_golfing_old.zip'}, {key: 'content/content_packs/pirep_golfing_new.zip'}]},
    })

    Aws::S3::Client.stub(:new, s3) do
      creator = ContentPacksCreator.new
      creator.send(:upload_content_pack, path)
      creator.send(:delete_old_uploaded_content_packs!, 'new')
    end

    upload = s3.api_requests.find {|request| request[:operation_name] == :put_object}
    assert_equal 'content/content_packs/pirep_golfing_new.zip', upload[:params][:key], 'Uploaded content pack to unexpected key'

    deletes = s3.api_requests.select {|request| request[:operation_name] == :delete_object}.map {|request| request[:params][:key]}
    assert_equal ['content/content_packs/pirep_golfing_old.zip'], deletes, 'Did not delete only the old uploaded content packs'
  ensure
    Rails.configuration.cdn_content_path = nil
  end
end
