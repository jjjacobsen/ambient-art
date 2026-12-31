require 'fileutils'
require 'open3'
require_relative 'state'

id, seconds = ARGV
abort 'Usage: image.rb VIDEO_ID [SECONDS]' unless /\A[\w-]{11}\z/.match?(id) && ARGV.size <= 2
abort 'Already processed' if SEEN_IDS.include?(id)
FileUtils.mkdir_p(ROOT, mode: 0o700)
path = File.join(ROOT, "#{id}-#{seconds ? Integer(seconds) : 'cover'}.jpg")
if File.size?(path)
  puts path
  exit
end
if seconds
  # Only request a silent video stream. Never fall back to a mixed stream.
  url, status = Open3.capture2('yt-dlp', '--no-playlist', '-f',
    'bv[acodec=none][height>=720][height<=1080]', '-g', "https://www.youtube.com/watch?v=#{id}")
  abort 'No suitable video-only stream' unless status.success?
  system('ffmpeg', '-nostdin', '-loglevel', 'quiet', '-y', '-ss', seconds, '-i', url.strip,
         '-an', '-frames:v', '1', '-q:v', '3', path, exception: true)
else
  system('curl', '-fsSL', '--max-time', '30', "https://i.ytimg.com/vi/#{id}/maxresdefault.jpg",
         '-o', path, exception: true)
end
abort "No frame extracted" unless File.size?(path)
puts path
