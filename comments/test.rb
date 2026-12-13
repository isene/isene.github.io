#!/usr/bin/env ruby
# Tests for comments.rb: ruby comments/test.rb
# Runs the CGI in a scratch folder, with a folder of .html files as the site.

require "fileutils"
require "json"
require "open3"
require "tmpdir"

SCRIPT = File.expand_path("comments.rb", __dir__)
$fails = 0
$count = 0

def check(name, ok)
  $count += 1
  return if ok
  $fails += 1
  puts "FAIL #{name}"
end

tmp = Dir.mktmpdir
dir = File.join(tmp, "data")
site = File.join(tmp, "site")
FileUtils.mkdir_p([dir, File.join(site, "2026/11")])
File.write(File.join(site, "2026/11/Hello.html"), "")
File.write(File.join(site, "2026/11/Quiet.html"), "")
env = { "BLOG_COMMENTS" => dir, "BLOG_SITE" => site }

cgi = lambda do |method, query, body = "", ip = "10.0.0.1"|
  e = env.merge("GATEWAY_INTERFACE" => "CGI/1.1", "REQUEST_METHOD" => method, "QUERY_STRING" => query,
                "CONTENT_LENGTH" => body.bytesize.to_s, "REMOTE_ADDR" => ip)
  o, = Open3.capture2(e, "ruby", SCRIPT, stdin_data: body)
  o.force_encoding("UTF-8")
  [o[/\AStatus: (\d+)/, 1].to_i, o.split("\r\n\r\n", 2).last.to_s, o]
end
list = ->(body) { JSON.parse(body) rescue nil }

s, b, o = cgi.call("GET", "post=2026/11/Hello")
check("no comments yet: an empty list", s == 200 && list.call(b) == [])
check("any page may read it", o.include?("Access-Control-Allow-Origin: *"))
s, b, = cgi.call("GET", "post=2026%2F11%2FHello")
check("an escaped slash works too", s == 200 && list.call(b) == [])

s, b, = cgi.call("POST", "post=2026/11/Hello", "Alice\nFirst line.\n\n\n\nSecond line.")
l = list.call(b)
check("a comment is kept and sent back", s == 200 && l.size == 1 && l[0]["n"] == "Alice")
check("new lines stay, but at most one empty line", l && l[0]["c"] == "First line.\n\nSecond line.")
check("one file per post", File.exist?(File.join(dir, "comments-2026-11-Hello.txt")))

s, = cgi.call("POST", "post=2026/11/Hello", "Bob\nToo soon.")
check("the same address waits 30 seconds", s == 429)
s, b, = cgi.call("POST", "post=2026/11/Hello", "\n<b>Hi</b> ‮evil\u0007", "10.0.0.2")
l = list.call(b)
check("no name: A reader", s == 200 && l.last["n"] == "A reader")
check("HTML kept as text, direction marks and bells gone", l.last["c"] == "<b>Hi</b> evil")

["../../etc/passwd", "2026/11/../x", "2026/11/a b", "2026/11/", "2026/1/Hello", "2026/11/Hello.html", ""].each_with_index do |bad, i|
  s, = cgi.call("POST", "post=#{bad}", "Eve\nHi", "10.0.1.#{i}")
  check("refused post #{bad.inspect}", s == 400)
end
s, = cgi.call("POST", "post=2026/11/Missing", "Eve\nHi", "10.0.2.1")
check("a post the site does not have gets no file", s == 404 && !File.exist?(File.join(dir, "comments-2026-11-Missing.txt")))
s, = cgi.call("POST", "post=2026/11/Hello", "Eve\n   ", "10.0.2.2")
check("an empty comment is refused", s == 400)
s, = cgi.call("POST", "post=2026/11/Hello", "#{"n" * 41}\nHi", "10.0.2.3")
check("a long name is refused", s == 400)
s, = cgi.call("POST", "post=2026/11/Hello", "Eve\n#{"x" * 6001}", "10.0.2.4")
check("a long text is refused", s == 400)
s, = cgi.call("POST", "post=2026/11/Hello", "x" * 30_000, "10.0.2.5")
check("a long body is refused", s == 413)
s, = cgi.call("POST", "post=2026/11/Hello", "Eve\n\xff\xfe".b, "10.0.2.6")
check("bytes that are not UTF-8 are refused", s == 400)
s, = cgi.call("DELETE", "post=2026/11/Hello")
check("other methods are refused", s == 405)

File.open(File.join(dir, "comments-2026-11-Hello.txt"), "a") { |f| f.puts("spoiled line", '{"t":"x"}') }
s, b, = cgi.call("GET", "post=2026/11/Hello")
check("lines spoiled by hand are left out", s == 200 && list.call(b).size == 2)

cgi.call("POST", "post=2026/11/Quiet", "Carol\nLate & last.", "10.0.3.1")
s, b, o = cgi.call("GET", "feed")
check("feed is Atom", s == 200 && o.include?("Content-Type: application/atom+xml") && b.include?("<feed xmlns="))
check("feed has every comment, newest first", b.scan("<entry>").size == 3 && b.index("Carol") < b.index("Alice"))
check("feed escapes the text", b.include?("Late &amp; last.") && b.include?("&lt;b&gt;Hi&lt;/b&gt;"))
check("feed links to the post", b.include?(%(href="#{site}/2026/11/Quiet.html#comments")))

s, b, = cgi.call("GET", "post=2026/11/Hello&react")
check("no reactions yet: {}", s == 200 && list.call(b) == {})
s, b, = cgi.call("POST", "post=2026/11/Hello&react=heart", "", "10.0.4.1")
check("a reaction is counted and the counts sent back", s == 200 && list.call(b) == { "heart" => 1 })
s, = cgi.call("POST", "post=2026/11/Hello&react=heart", "", "10.0.4.1")
check("the same address gives the same reaction once in 30 seconds", s == 429)
s, b, = cgi.call("POST", "post=2026/11/Hello&react=wow", "", "10.0.4.1")
check("but may give another", s == 200 && list.call(b) == { "heart" => 1, "wow" => 1 })
s, b, = cgi.call("POST", "post=2026/11/Quiet&react=heart", "", "10.0.4.1")
check("or the same to another post", s == 200 && list.call(b) == { "heart" => 1 })
s, = cgi.call("POST", "post=2026/11/Hello", "Dan\nAfter my reaction.", "10.0.4.1")
check("a reaction does not hold back a comment", s == 200)
cgi.call("POST", "post=2026/11/Hello&react=heart", "", "10.0.4.2")
s, b, = cgi.call("GET", "post=2026/11/Hello&react")
check("reactions add up", s == 200 && list.call(b) == { "heart" => 2, "wow" => 1 })
s, = cgi.call("POST", "post=2026/11/Hello&react=poo", "", "10.0.4.3")
check("an unknown reaction is refused", s == 400)
s, = cgi.call("POST", "post=2026/11/Missing&react=heart", "", "10.0.4.3")
check("a post the site does not have gets no file", s == 404 && !File.exist?(File.join(dir, "react-2026-11-Missing.txt")))
s, = cgi.call("POST", "post=../x&react=heart", "", "10.0.4.4")
check("a reaction to a bad post is refused", s == 400)
File.write(File.join(dir, "react-2026-11-Quiet.txt"), '{"heart":"x","evil":9,"wow":2}')
s, b, = cgi.call("GET", "post=2026/11/Quiet&react")
check("counts spoiled by hand are left out", s == 200 && list.call(b) == { "wow" => 2 })

s, b, = cgi.call("GET", "counts")
check("counts: the comments of each post", s == 200 && list.call(b) == { "2026/11/Hello" => 3, "2026/11/Quiet" => 1 })

FileUtils.rm_rf(tmp)
puts "#{$count - $fails} of #{$count} passed"
exit($fails.zero? ? 0 : 1)
