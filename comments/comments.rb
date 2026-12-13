#!/usr/bin/env ruby
# Comments under the posts on isene.org. Anyone may write one: no login,
# no outside service. A CGI script on isene.com, linked from
# cgi-bin/comments.rb. Ruby 2.7 and its standard library, nothing else.
#
#   GET  comments.rb?post=2026/09/Slug   the comments, oldest first, as JSON:
#                                        [{"t": 1760000000, "n": "Alice", "c": "Nice."}]
#   POST comments.rb?post=2026/09/Slug   body: a name, a new line, the text;
#                                        the answer is the comments with it
#   GET  comments.rb?feed                the newest comments of all posts, as Atom
#   GET  comments.rb?counts              the number of comments of each post, as
#                                        JSON: {"2026/09/Slug": 3}
#   GET  comments.rb?post=…&react        the reactions, as JSON: {"heart": 4}
#   POST comments.rb?post=…&react=heart  adds one; the answer is the new counts
#
# A comment shows at once. To take one out, delete its line in
# comments-YYYY-MM-Slug.txt in DIR (/home/geir/blogcomments, group
# www-data, mode 2770). One address may send a comment every 30 seconds.
#
# What it touches: recent.txt, and one comments-*.txt and one react-*.txt
# per post in DIR, nothing else. A reaction is one of REACT. One address
# may give a post the same one once every 30 seconds; the page itself lets
# a reader give each once. The post is checked against a strict pattern, and its
# first comment only after the post is found on the site, so a request
# cannot name a file. The text is kept and sent as text; the page shows
# it as text, never as HTML, so a link in a comment cannot be clicked.

require "cgi"
require "digest"
require "json"
require "net/http"
require "time"

DIR = ENV["BLOG_COMMENTS"] || "/home/geir/blogcomments"
SITE = ENV["BLOG_SITE"] || "https://isene.org" # tests: a folder of .html files
SELF = "https://isene.com/cgi-bin/comments.rb"
POST = %r{\A(\d{4})/(\d{2})/([A-Za-z0-9][A-Za-z0-9_-]{0,120})\z}.freeze
KEEP = 300
FEED = 30
WAIT = 30
CROWD = 1000
NAME = 40
TEXT = 6000
REACT = %w[heart clap laugh wow think].freeze

File.umask(0o007)

def reply(status, body, type = "application/json")
  print "Status: #{status}\r\n"
  print "Content-Type: #{type}; charset=utf-8\r\n"
  print "Access-Control-Allow-Origin: *\r\n"
  print "Cache-Control: no-store\r\n"
  print "X-Content-Type-Options: nosniff\r\n\r\n"
  print body
  exit
end

def refuse(status, why)
  reply(status, why + "\n", "text/plain")
end

def file(post, kind = "comments")
  File.join(DIR, "#{kind}-#{post.tr("/", "-")}.txt")
end

# A kept comment: a time, a name and a text, each checked again, so a
# line spoiled by hand is left out rather than sent.
def parse(line)
  h = JSON.parse(line)
  return nil unless h.is_a?(Hash) && h["t"].is_a?(Integer) && h["n"].is_a?(String) && h["c"].is_a?(String)
  return nil if h["n"].length > NAME || h["c"].empty? || h["c"].length > TEXT
  { "t" => h["t"], "n" => h["n"], "c" => h["c"] }
rescue JSON::ParserError
  nil
end

def read(name)
  File.exist?(name) ? File.readlines(name, encoding: "UTF-8").map { |l| parse(l) }.compact : []
end

# Text as typed, less what could fool a reader: control characters (new
# lines stay in the text) and the marks that turn writing right to left.
def clean(s, lines)
  s = s.gsub(/\r\n?/, "\n")
  s = s.gsub(/[‪-‮⁦-⁩‎‏]/, "")
  s = lines ? s.gsub(/[\p{Cc}&&[^\n]]/, "") : s.gsub(/\p{Cc}/, " ")
  s = s.gsub(/\n{3,}/, "\n\n") if lines
  s.strip
end

# One comment (or one reaction to a post) per address every WAIT seconds.
# Addresses are kept only as a short hash, and only for that long.
def allowed?(what = "")
  addr = ENV["REMOTE_ADDR"].to_s
  addr = addr.split(":").first(4).join(":") if addr.include?(":")
  key = Digest::SHA256.hexdigest("blog-comments:#{what}#{addr}")[0, 16]
  now = Time.now.to_i
  File.open(File.join(DIR, "recent.txt"), File::RDWR | File::CREAT, 0o660) do |f|
    f.flock(File::LOCK_EX)
    seen = f.read.lines.map(&:split).select { |_, t| now - t.to_i < WAIT }
    return false if seen.size >= CROWD || seen.any? { |k, _| k == key }
    seen << [key, now.to_s]
    f.rewind
    f.truncate(0)
    f.write(seen.map { |k, t| "#{k} #{t}\n" }.join)
  end
  true
end

# Is the post on the site? Asked once, before its first comment.
def published?(post)
  return File.exist?(File.join(SITE, post + ".html")) unless SITE.start_with?("http")
  uri = URI("#{SITE}/#{post}.html")
  Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 5) do |h|
    h.head(uri.path).is_a?(Net::HTTPSuccess)
  end
rescue StandardError
  false
end

# Each post that has comments, with its file: ["2026/09/Slug", name].
def posts
  Dir.glob(File.join(DIR, "comments-*.txt")).filter_map do |name|
    m = File.basename(name).match(/\Acomments-(\d{4})-(\d{2})-(.+)\.txt\z/)
    ["#{m[1]}/#{m[2]}/#{m[3]}", name] if m
  end
end

def counts
  reply("200 OK", JSON.generate(posts.to_h { |post, name| [post, read(name).size] }))
end

def feed
  all = posts.flat_map { |post, name| read(name).last(FEED).map { |c| c.merge("p" => post) } }
  newest = all.max_by(FEED) { |c| c["t"] }
  h = ->(s) { CGI.escapeHTML(s) }
  stamp = ->(t) { Time.at(t).utc.iso8601 }
  entries = newest.map do |c|
    link = "#{SITE}/#{c["p"]}.html#comments"
    slug = c["p"].split("/").last.tr("-", " ")
    "<entry><title>#{h.call("#{c["n"]} on #{slug}")}</title><link href=\"#{h.call(link)}\"/>" \
      "<id>#{h.call("#{link}-#{c["t"]}")}</id><updated>#{stamp.call(c["t"])}</updated>" \
      "<author><name>#{h.call(c["n"])}</name></author><content type=\"text\">#{h.call(c["c"])}</content></entry>\n"
  end
  updated = stamp.call(newest.empty? ? 0 : newest.first["t"])
  reply("200 OK", <<~XML, "application/atom+xml")
    <?xml version="1.0" encoding="utf-8"?>
    <feed xmlns="http://www.w3.org/2005/Atom"><title>Comments on isene.org</title>
    <link href="#{SELF}?feed" rel="self"/><id>#{SELF}?feed</id><updated>#{updated}</updated>
    #{entries.join}</feed>
  XML
end

# The kept counts, each checked again: only known reactions, only numbers.
def counted(text)
  h = JSON.parse(text)
  h.is_a?(Hash) ? h.select { |k, v| REACT.include?(k) && v.is_a?(Integer) && v.positive? } : {}
rescue JSON::ParserError
  {}
end

def react(post, query)
  name = file(post, "react")
  case ENV["REQUEST_METHOD"]
  when "GET", "HEAD"
    reply("200 OK", JSON.generate(File.exist?(name) ? counted(File.read(name)) : {}))
  when "POST"
    kind = query[/(?:\A|&)react=([a-z]+)/, 1]
    refuse("400 Bad Request", "Which reaction?") unless REACT.include?(kind)
    refuse("404 Not Found", "No such post.") unless File.exist?(name) || File.exist?(file(post)) || published?(post)
    refuse("429 Too Many Requests", "You did that a moment ago.") unless allowed?("react:#{post}:#{kind}:")
    File.open(name, File::RDWR | File::CREAT, 0o660) do |f|
      f.flock(File::LOCK_EX)
      n = counted(f.read)
      n[kind] = n.fetch(kind, 0) + 1
      f.rewind
      f.truncate(0)
      f.write(JSON.generate(n) + "\n")
      f.flush
      reply("200 OK", JSON.generate(n))
    end
  else
    refuse("405 Method Not Allowed", "GET or POST.")
  end
end

begin
  query = ENV["QUERY_STRING"].to_s
  feed if query == "feed" && %w[GET HEAD].include?(ENV["REQUEST_METHOD"])
  counts if query == "counts" && %w[GET HEAD].include?(ENV["REQUEST_METHOD"])
  post = CGI.unescape(query[/(?:\A|&)post=([^&]*)/, 1].to_s)
  refuse("400 Bad Request", "Which post?") unless post.match?(POST)
  react(post, query) if query.match?(/(?:\A|&)react(?:=|&|\z)/)
  case ENV["REQUEST_METHOD"]
  when "GET", "HEAD"
    reply("200 OK", JSON.generate(read(file(post))))
  when "POST"
    len = ENV["CONTENT_LENGTH"].to_i
    refuse("413 Payload Too Large", "Too long.") if len > 4 * (NAME + TEXT) + 1
    refuse("400 Bad Request", "Send a name, a new line and the text.") if len < 1
    body = $stdin.read(len).to_s.force_encoding("UTF-8")
    refuse("400 Bad Request", "Send text as UTF-8.") unless body.valid_encoding?
    name, text = body.split("\n", 2)
    name = clean(name.to_s, false)
    text = clean(text.to_s, true)
    name = "A reader" if name.empty?
    refuse("400 Bad Request", "A name of at most #{NAME} letters.") if name.length > NAME
    refuse("400 Bad Request", "Write something.") if text.empty?
    refuse("400 Bad Request", "At most #{TEXT} letters.") if text.length > TEXT
    refuse("404 Not Found", "No such post.") unless File.exist?(file(post)) || published?(post)
    refuse("429 Too Many Requests", "One comment every #{WAIT} seconds.") unless allowed?
    entry = { "t" => Time.now.to_i, "n" => name, "c" => text }
    File.open(file(post), File::RDWR | File::CREAT, 0o660) do |f|
      f.flock(File::LOCK_EX)
      list = f.read.force_encoding("UTF-8").lines.map { |l| parse(l) }.compact
      list = (list << entry).last(KEEP)
      f.rewind
      f.truncate(0)
      f.write(list.map { |e| JSON.generate(e) + "\n" }.join)
      f.flush
      reply("200 OK", JSON.generate(list))
    end
  else
    refuse("405 Method Not Allowed", "GET or POST.")
  end
rescue StandardError => e
  warn "blog-comments: #{e.class}: #{e.message}"
  refuse("500 Internal Server Error", "Try again later.")
end
