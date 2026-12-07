# frozen_string_literal: true

# Server-side profile photo pipeline: resize, WebP, strip EXIF/GPS (FC2).
# Traceability: [REQ-USER-005] [REQ-ARCH-001]
class ProfilePhotoProcessor
  MAX_BYTES = ImageDimensions::MAX_BYTES
  MAX_SIDE = ImageDimensions::MAX_LONGEST_SIDE

  # [REQ-USER-005] Attach/replace processed profile photo on User.
  def self.attach!(user:, io:, filename:)
    new(user: user, io: io, filename: filename).attach!
  end

  def initialize(user:, io:, filename:)
    @user = user
    @io = io
    @filename = filename.to_s
  end

  # [REQ-USER-005] Pre: user persisted, filename present, bytes within limit.
  # Post: profile_photo attached as WebP without EXIF GPS.
  def attach!
    raise ArgumentError, "Pre-condition failed: user must be persisted" unless @user.persisted?
    raise ArgumentError, "Pre-condition failed: filename required" if @filename.strip.empty?

    bytes = read_limited_bytes!
    processed = process_with_vips(bytes)
    @user.profile_photo.attach(
      io: StringIO.new(processed),
      filename: webp_filename,
      content_type: "image/webp"
    )
    raise "Post-condition failed: profile photo not attached" unless @user.profile_photo.attached?

    @user.profile_photo.attachment
  end

  private

  def read_limited_bytes!
    data = @io.read
    raise ArgumentError, "image exceeds #{MAX_BYTES} bytes" if data.bytesize > MAX_BYTES
    raise ArgumentError, "image is empty" if data.bytesize.zero?

    data
  end

  def process_with_vips(bytes)
    require "image_processing/vips"
    require "vips"

    source = Tempfile.new([ "profile-src", ".bin" ])
    source.binmode
    source.write(bytes)
    source.flush
    pipeline = ImageProcessing::Vips
                 .source(source.path)
                 .resize_to_limit(MAX_SIDE, MAX_SIDE)
                 .convert("webp")
                 .saver(strip: true)
    result = pipeline.call
    output = File.binread(result.path)
    File.delete(result.path) if File.exist?(result.path)
    raise "Post-condition failed: processed image empty" if output.bytesize.zero?

    output
  ensure
    if source
      source.close
      source.unlink
    end
  end

  def webp_filename
    base = File.basename(@filename, ".*")
    base = "avatar" if base.strip.empty?
    "#{base}.webp"
  end
end
