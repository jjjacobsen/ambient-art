require 'cgi'
require_relative 'state'

raw = File.read(ARGV.fetch(0), encoding: 'UTF-8')
rows = {}
if raw.lstrip.start_with?('[')
  JSON.parse(raw).each do |item|
    match = item['titleUrl'].to_s.match(/[?&]v=([\w-]{11})(?:[&#]|$)/)
    next unless match
    id = match[1]
    next if SEEN_IDS.include?(id) || rows.key?(id)
    title = item['title'].to_s.sub(/\AWatched /, '')
    channel = item.dig('subtitles', 0, 'name').to_s
    rows[id] = { 'title' => title, 'channel' => channel }
  end
else
  raw.scan(%r{<a\s+[^>]*href="https?://(?:www\.)?youtube\.com/watch\?v=([\w-]{11})[^"]*"[^>]*>([^<]*)</a>(?:\s*<br\s*/?>\s*<a\s+[^>]*href="https?://(?:www\.)?youtube\.com/(?:channel/|@|c/|user/)[^"]*"[^>]*>([^<]*)</a>)?}).each do |id, title, channel|
    next if SEEN_IDS.include?(id) || rows.key?(id)
    rows[id] = { 'title' => CGI.unescapeHTML(title).strip, 'channel' => CGI.unescapeHTML(channel.to_s).strip }
  end
end

puts JSON.generate(rows)
