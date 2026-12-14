class MediaUploadSafety
  ALLOWED = {
    "image/png" => "png",
    "image/jpeg" => "jpeg",
    "image/webp" => "webp"
  }.freeze
  MAX_BYTES = 5.megabytes

  def self.valid?(upload)
    return false unless upload.respond_to?(:tempfile) && upload.respond_to?(:size)
    return false unless ALLOWED.key?(upload.content_type)
    return false unless upload.size.positive? && upload.size <= MAX_BYTES

    io = upload.tempfile
    position = io.pos
    begin
      io.rewind
      signature = io.read(16).to_s.b
      case upload.content_type
      when "image/png"
        signature.start_with?("\x89PNG\r\n\x1A\n".b)
      when "image/jpeg"
        signature.start_with?("\xFF\xD8\xFF".b)
      when "image/webp"
        signature.start_with?("RIFF") && signature.byteslice(8, 4) == "WEBP"
      else
        false
      end
    ensure
      io.seek(position)
    end
  rescue IOError, Errno::ENOENT
    false
  end
end
