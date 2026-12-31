require 'digest'
require 'fileutils'
require 'open3'
require_relative 'state'

manifest, mode = ARGV
abort 'Usage: import.rb REVIEW.json [--import]' unless manifest && ARGV.size <= 2 && [nil, '--import'].include?(mode)
review = JSON.parse(File.read(manifest))
selected = review.fetch('selected')
reviewed = review.fetch('reviewed')
abort 'Unreviewed selection' unless (selected.keys - reviewed).empty?
receipts = File.join(ROOT, 'receipts')
FileUtils.mkdir_p(receipts, mode: 0o700) if mode
count = 0
selected.each do |id, item|
  next if SEEN_IDS.include?(id)
  abort 'Invalid video ID' unless /\A[\w-]{11}\z/.match?(id)
  bytes = File.binread(File.expand_path(item.fetch('file'), ROOT))
  hash = Digest::SHA256.hexdigest(bytes)
  next unless IMPORTED_HASHES.add?(hash)
  receipt = File.join(receipts, "#{id}.json")
  abort "Check prior submission for #{id}" if File.exist?(receipt)
  count += 1
  next unless mode

  # An empty receipt blocks a second submission after an uncertain result.
  File.open(receipt, 'wx', 0o600) do |file|
    raw, status = Open3.capture2('bubbleterm', 'photos', 'import', '-album', 'Ambient Art', stdin_data: bytes)
    file.write(raw)
    abort "Verify #{id} in Photos before retrying" unless status.success?
    result = JSON.parse(raw)
    abort 'Unexpected album' unless result.fetch('album') == 'Ambient Art'
    entry = { id: id, sha256: hash, photo_id: result.fetch('id') }
    File.open(IMPORTS, 'a', 0o600) { |log| log.puts(JSON.generate(entry)) }
  end
end
if mode
  File.write("#{SEEN}.tmp", JSON.generate(SEEN_IDS.merge(reviewed).to_a), perm: 0o600)
  File.rename("#{SEEN}.tmp", SEEN)
end
puts "#{mode ? 'Imported' : 'Would import'}: #{count}"
