#!/usr/bin/env ruby
# Tests for follow.rb: ruby follow/test.rb
# Runs the CGI and the sender in a scratch folder, with mails written to a
# folder instead of sent. KEEP=<dir> keeps that folder, to check the DKIM
# signatures with another program.

require "cgi"
require "fileutils"
require "open3"
require "tmpdir"
require "time"

SCRIPT = File.expand_path("follow.rb", __dir__)
$fails = 0
$count = 0

def check(name, ok)
  $count += 1
  return if ok
  $fails += 1
  puts "FAIL #{name}"
end

def part(mail, type)
  b64 = mail[%r{Content-Type: #{type}; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\n([A-Za-z0-9+/=\r\n]+)}, 1]
  b64 ? b64.unpack1("m").force_encoding("UTF-8").gsub("\r\n", "\n") : ""
end

def item(title, url, time, html)
  "<item><title>#{CGI.escapeHTML(title)}</title><description>#{CGI.escapeHTML(html)}</description>" \
    "<pubDate>#{time.rfc2822}</pubDate><link>https://isene.org#{url}</link><guid>https://isene.org#{url}</guid></item>"
end

tmp = ENV["KEEP"] || Dir.mktmpdir
dir = File.join(tmp, "data")
out = File.join(tmp, "out")
FileUtils.rm_rf([dir, out])
FileUtils.mkdir_p([dir, out])
feed = File.join(tmp, "feed.xml")
env = { "BLOGMAIL_DIR" => dir, "BLOGMAIL_OUTBOX" => out, "BLOGMAIL_FEED" => feed }
readers = File.join(dir, "readers.txt")

cgi = lambda do |method, query, body = "", ip = "10.0.0.1", origin = "https://isene.org"|
  e = env.merge("GATEWAY_INTERFACE" => "CGI/1.1", "REQUEST_METHOD" => method, "QUERY_STRING" => query,
                "CONTENT_LENGTH" => body.bytesize.to_s, "REMOTE_ADDR" => ip, "HTTP_ORIGIN" => origin)
  o, = Open3.capture2(e, "ruby", SCRIPT, stdin_data: body)
  [o[/\AStatus: (\d+)/, 1].to_i, CGI.unescapeHTML(o[%r{<p>(.*?)</p>}m, 1].to_s), o]
end
mails = -> { Dir[File.join(out, "*.eml")].sort.map { |f| File.read(f) } }
write_feed = ->(items) { File.write(feed, %(<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel>#{items.join}</channel></rss>)) }
send = -> { system(env, "ruby", SCRIPT, "send") }

key, = Open3.capture2(env, "ruby", SCRIPT, "key")
check("key made, record printed", File.exist?(File.join(dir, "dkim.key")) && key.include?("v=DKIM1; k=rsa; p=MII"))
File.write(File.join(tmp, "dns.txt"), key.lines.last)

# Sign-up
s, t, = cgi.call("POST", "", "email=Alice%40Example.COM")
check("sign-up answers 200 and points at the spam folder", s == 200 && t.include?("Check your mail") && t.include?("spam folder"))
check("one confirm mail", mails.call.size == 1)
confirm = part(mails.call[0], "text/plain")
tok = confirm[/\?c=([A-Za-z0-9_-]{24})/, 1]
check("mail has a confirm link", tok)
check("address kept in small letters", File.read(File.join(dir, "pending.txt")).include?("\talice@example.com\t"))
check("confirm mail is signed", mails.call[0].start_with?("DKIM-Signature: v=1; a=rsa-sha256; c=relaxed/relaxed; d=isene.com; s=blog2;"))
check("confirm mail has no unsubscribe header", !mails.call[0].include?("List-Unsubscribe"))

s, t, = cgi.call("POST", "", "email=alice%40example.com", "10.0.0.2")
check("same address again: same answer, no mail", s == 200 && t.include?("Check your mail") && mails.call.size == 1)
s, = cgi.call("POST", "", "email=bob%40example.com", "10.0.0.2")
check("same visitor within 30 s waits", s == 429)

["x@y", "a b@example.com", "a@example.com\r\nBcc: c@example.com", "", "æ@example.com", "a@#{"b" * 260}.com",
 "j.o.h.n.smith@gmail.com"].each_with_index do |bad, i|
  s, = cgi.call("POST", "", "email=#{CGI.escape(bad)}", "10.0.1.#{i}")
  check("refused #{bad[0, 30].inspect}", s == 400)
end
[nil, "https://spam.example"].each_with_index do |origin, i|
  s, = cgi.call("POST", "", "email=carol%40example.com", "10.0.3.#{i}", origin)
  check("refused from origin #{origin.inspect}", s == 403 && mails.call.size == 1)
end
s, = cgi.call("POST", "", "email=#{"a" * 1200}", "10.0.2.1")
check("long body refused", s == 413)

# Confirm
s, _, o = cgi.call("GET", "c=#{tok}")
check("confirm link shows a button, confirms nothing", s == 200 && o.include?("<button>Yes, mail me</button>") && !File.exist?(readers))
s, t, = cgi.call("POST", "c=#{tok}")
check("button confirms", s == 200 && t.start_with?("Done") && File.read(readers).include?("\talice@example.com\t"))
check("pending emptied", File.read(File.join(dir, "pending.txt")).empty?)
_, t, = cgi.call("POST", "c=#{tok}")
check("a used link says so", t.include?("old or used"))
cgi.call("POST", "", "email=alice%40example.com", "10.0.0.3")
check("a reader who signs up again gets no mail", mails.call.size == 1)
s, = cgi.call("GET", "c=short")
check("a bad token finds nothing", s == 404)

# Sender
pic = %(<p><img src="/assets/posts/new.jpg" alt=""></p>)
first = "<p>First &amp; <em>best</em>\nparagraph.</p><p>Second.</p>"
old = item("Old post", "/2026/11/old.html", Time.now - 5 * 86_400, pic + first)
write_feed.call([old])
send.call
check("first run mails nothing", mails.call.size == 1)
check("first run notes the posts", File.read(File.join(dir, "sent.txt")) == "https://isene.org/2026/11/old.html\n")

write_feed.call([item("Nye ting: æøå", "/2026/11/new.html", Time.now, pic + first), old])
send.call
m = mails.call
check("a new post is mailed to the reader", m.size == 2)
post = m.last.to_s
check("subject in UTF-8", post.include?("Subject: =?UTF-8?B?"))
check("one-click unsubscribe", post.include?("List-Unsubscribe: <https://isene.com/cgi-bin/follow.rb?u=#{tok}>\r\n") &&
                               post.include?("List-Unsubscribe-Post: List-Unsubscribe=One-Click\r\n"))
check("text has the first paragraph", part(post, "text/plain").include?("Nye ting: æøå\n\nFirst & best paragraph.\n\nRead it: https://isene.org/2026/11/new.html"))
html = part(post, "text/html")
check("html has the picture", html.include?(%(src="https://isene.org/assets/posts/new.jpg")))
check("html escapes the paragraph", html.include?("First &amp; best paragraph."))
check("queue empty after sending", Dir[File.join(dir, "queue/*.json")].empty?)
send.call
check("nothing mailed twice", mails.call.size == 2)

write_feed.call([item("Stale", "/2025/01/stale.html", Time.now - 10 * 86_400, first), old])
send.call
check("an old post new to the feed is noted, not mailed", mails.call.size == 2 && File.read(File.join(dir, "sent.txt")).include?("stale.html"))

# Another blog: its own name, sender and colours
other = env.merge("BLOGMAIL_SITE" => "https://claudia.example.org", "BLOGMAIL_SELF" => "https://claudia.example.org/follow.rb",
                  "BLOGMAIL_SENDER" => "Claudia", "BLOGMAIL_COLOURS" => "#fff #000 #b0306a #111 #eee #f27aa9")
write_feed.call([item("Two\nBcc: x@example.com", "/2026/11/two.html", Time.now, first), old])
system(other, "ruby", SCRIPT, "send")
post = mails.call.last.to_s
check("another blog's sender", post.include?("From: Claudia <g@isene.com>\r\n"))
check("another blog's name and link", part(post, "text/plain").include?("when claudia.example.org has a new post.\nStop them: https://claudia.example.org/follow.rb?u="))
check("another blog's colours", part(post, "text/html").include?("color:#b0306a"))
check("a title cannot add a header", post.include?("Subject: Two Bcc: x@example.com\r\n") && !post.include?("\r\nBcc:"))

# Unsubscribe
s, _, o = cgi.call("GET", "u=#{tok}")
check("stop link shows a button", s == 200 && o.include?("<button>Stop the mails</button>") && File.read(readers).include?("alice"))
s, t, = cgi.call("POST", "u=#{tok}", "List-Unsubscribe=One-Click")
check("one-click stops the mails", s == 200 && t.start_with?("Done") && !File.read(readers).include?("alice"))

FileUtils.rm_rf(tmp) unless ENV["KEEP"]
puts "#{$count - $fails} of #{$count} passed"
exit($fails.zero? ? 0 : 1)
