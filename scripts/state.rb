require 'json'
require 'set'

ROOT = File.expand_path('~/.local/share/architecture-inspiration')
SEEN = File.join(ROOT, 'seen.json')
IMPORTS = File.join(ROOT, 'imports.jsonl')
seen = File.exist?(SEEN) ? JSON.parse(File.read(SEEN)) : []
SEEN_IDS = seen.to_set
IMPORTED_HASHES = Set.new
if File.exist?(IMPORTS)
  File.foreach(IMPORTS) do |line|
    entry = JSON.parse(line)
    SEEN_IDS << entry.fetch('id')
    IMPORTED_HASHES << entry.fetch('sha256')
  end
end
