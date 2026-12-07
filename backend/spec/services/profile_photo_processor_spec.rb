# frozen_string_literal: true

require "rails_helper"
require "vips"

# [REQ-USER-005] [REQ-ARCH-001] O11A/FC2 — profile photo attach pipeline.
RSpec.describe ProfilePhotoProcessor do
  let(:user) { create(:user, username: "photo_owner") }

  def build_png(width:, height:)
    image = Vips::Image.black(width, height).copy(interpretation: :srgb)
    tmp = Tempfile.new([ "profile-src", ".png" ])
    image.write_to_file(tmp.path)
    tmp.rewind
    tmp
  end

  it "attaches a WebP profile photo resized ≤1600px with EXIF/GPS stripped [REQ-USER-005]" do
    file = build_png(width: 2000, height: 1000)
    attachment = described_class.attach!(user: user, io: file, filename: "avatar.png")
    user.reload

    expect(user.profile_photo).to be_attached
    expect(attachment.blob.content_type).to eq("image/webp")
    downloaded = attachment.blob.download
    processed = Vips::Image.new_from_buffer(downloaded, "")
    expect([ processed.width, processed.height ].max).to be <= 1600
    expect(processed.get_fields.grep(/exif|gps/i)).to be_empty
  ensure
    file.close!
  end

  it "replaces an existing profile photo [REQ-USER-005]" do
    first = build_png(width: 100, height: 100)
    described_class.attach!(user: user, io: first, filename: "one.png")
    first.close!
    second = build_png(width: 120, height: 120)
    described_class.attach!(user: user, io: second, filename: "two.png")
    user.reload
    expect(user.profile_photo).to be_attached
    expect(user.profile_photo.filename.to_s).to eq("two.webp")
  ensure
    second&.close!
  end

  it "rejects images larger than the shared byte limit [REQ-USER-005]" do
    big = StringIO.new("x" * (ImageDimensions::MAX_BYTES + 1))
    expect {
      described_class.attach!(user: user, io: big, filename: "big.png")
    }.to raise_error(ArgumentError, /bytes/i)
  end
end
