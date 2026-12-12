#!/usr/bin/env ruby
# New blog posts by mail, sent by isene.com itself. No outside service:
# each mail goes straight to the reader's own mail server, signed with
# DKIM for isene.com. Ruby 2.7 and its standard library, nothing else.
#
# As a CGI script, linked from cgi-bin/follow.rb:
#   POST email=<address>   sign up; mails a link to confirm
#   GET  ?c=<token>        a page with a button that confirms (POST ?c=)
#   GET  ?u=<token>        a page with a button that stops the mails
#   POST ?u=<token>        stops them at once (the one-click unsubscribe
#                          that mail programs offer, RFC 8058)
#
# From cron, once an hour:  follow.rb send
#   reads the blog's feed.xml, mails each post it has not mailed before
#   to every reader, and tries again the mails a server asked to wait.
#   The first run only notes the posts that are there already.
#
# Once, to set up:  follow.rb key
#   makes the DKIM key and prints the DNS record for its public half.
#
# DIR (/home/geir/blogmail, group www-data, mode 2770) holds:
#   readers.txt   token, address, time: who gets mail
#   pending.txt   the same, for sign-ups not yet confirmed (kept a week)
#   sent.txt      the posts already mailed, one link per line
#   queue/        mails waiting for another try (kept three days)
#   dkim.key      the private key, mode 640
#   log.txt       what was sent, and what failed
#
# Another blog uses it with its own folder and feed, and these, all from
# the web server (fastcgi_param) and the cron line: BLOGMAIL_SELF (this
# script's URL), BLOGMAIL_SITE, BLOGMAIL_SENDER (the name the mails come
# from) and BLOGMAIL_COLOURS (page, text and links, light then dark).
#
# Safety: one confirm mail per address a day, one sign-up per visitor
# every 30 seconds, 30 confirm mails an hour in all, and a sign-up only
# from a page on the blog (its Origin header). Addresses stay in
# DIR. The mails have no tracking pixel and no rewritten links.

require "cgi"
require "digest"
require "json"
# Ruby 2.7 on the server loads two copies of net/protocol: its own for
# net/http and the gem's for the newer net-smtp. They agree, so the
# warnings about it are hidden; they would fill the web server's log.
verbose, $VERBOSE = $VERBOSE, nil
require "net/http"
require "net/smtp"
$VERBOSE = verbose
require "openssl"
require "resolv"
require "rexml/document"
require "securerandom"
require "time"

DIR = ENV["BLOGMAIL_DIR"] || "/home/geir/blogmail"
FEED = ENV["BLOGMAIL_FEED"] || "https://isene.org/feed.xml"
OUTBOX = ENV["BLOGMAIL_OUTBOX"] # tests: mails go to this folder, not out
SELF = ENV["BLOGMAIL_SELF"] || "https://isene.com/cgi-bin/follow.rb"
SITE = ENV["BLOGMAIL_SITE"] || "https://isene.org"
NAME = SITE.sub(%r{\Ahttps?://}, "")
SENDER = ENV["BLOGMAIL_SENDER"] || "Geir Isene"
BG, FG, ACCENT, DARK_BG, DARK_FG, DARK_ACCENT = (ENV["BLOGMAIL_COLOURS"] || "#f1ebdf #1c1c1a #a3640c #0e0e0e #d8d4cc #d9a441").split
FROM = "g@isene.com"
DOMAIN = "isene.com"
SELECTOR = "blog2"
WAIT = 30
HOURLY = 30
DAY = 86_400
FRESH = 3 * DAY
SIGNED = %w[from to subject date message-id mime-version content-type list-unsubscribe list-unsubscribe-post].freeze

File.umask(0o007)

def path(name)
  File.join(DIR, name)
end

def log(text)
  File.open(path("log.txt"), "a") { |f| f.puts("#{Time.now.utc.iso8601} #{text}") }
rescue StandardError
  nil
end

# A list is one row per line: token, address, time, split by tabs.
def rows(name)
  return [] unless File.exist?(path(name))
  File.readlines(path(name)).map { |l| l.chomp.split("\t") }.select { |r| r.size == 3 }
end

# Change a list under a lock. The block changes the rows in place; what
# it returns is what edit returns.
def edit(name)
  File.open(path(name), File::RDWR | File::CREAT, 0o660) do |f|
    f.flock(File::LOCK_EX)
    list = f.read.lines.map { |l| l.chomp.split("\t") }.select { |r| r.size == 3 }
    answer = yield list
    f.rewind
    f.truncate(0)
    f.write(list.map { |r| r.join("\t") + "\n" }.join)
    answer
  end
end

# A plain address in small letters, or nil. Letters outside ASCII, spaces, brackets and new
# lines never pass, so an address cannot add a header to a mail.
def address(text)
  a = text.to_s.strip
  return nil if a.length > 254 || a !~ /\A[A-Za-z0-9.+_'-]{1,64}@([A-Za-z0-9-]{1,63}\.)+[A-Za-z]{2,63}\z/
  # Gmail ignores dots, so bots sign up strangers as j.o.h.n.smith@gmail.com
  # (54 such sign-ups on isene.org, 5 to 9 Dec 2026). People use two at most.
  return nil if a =~ /@(gmail|googlemail)\.com\z/i && a.split("@").first.count(".") > 2
  a.downcase
end

def token(text)
  text.to_s[/\A[A-Za-z0-9_-]{24}\z/]
end

# --- Mail ---------------------------------------------------------------

def encode(text)
  return text if text.ascii_only?
  text.scan(/.{1,10}/m).map { |c| "=?UTF-8?B?#{[c].pack("m0")}?=" }.join("\r\n ")
end

def base64(text)
  [text.gsub(/\r?\n/, "\r\n")].pack("m").gsub("\n", "\r\n")
end

def relaxed_header(name, value)
  "#{name.downcase}:#{value.gsub(/\r\n(?=[ \t])/, "").gsub(/[ \t]+/, " ").strip}"
end

def relaxed_body(body)
  b = body.split("\r\n", -1).map { |l| l.gsub(/[ \t]+/, " ").rstrip }.join("\r\n").sub(/(\r\n)+\z/, "")
  b.empty? ? "" : b + "\r\n"
end

# The whole mail, DKIM-signed (rsa-sha256, relaxed/relaxed, RFC 6376).
def message(to, subject, text, html = nil, unsub = nil)
  # A title in one line, so it cannot add a header to the mail.
  head = [["From", "#{SENDER} <#{FROM}>"], ["To", to], ["Subject", encode(subject.gsub(/\s+/, " ").strip)],
          ["Date", Time.now.rfc2822], ["Message-ID", "<#{SecureRandom.hex(12)}@#{DOMAIN}>"], ["MIME-Version", "1.0"]]
  head += [["List-Unsubscribe", "<#{unsub}>"], ["List-Unsubscribe-Post", "List-Unsubscribe=One-Click"]] if unsub
  if html
    b = "=_#{SecureRandom.hex(8)}"
    head << ["Content-Type", "multipart/alternative; boundary=\"#{b}\""]
    part = ->(type, s) { "--#{b}\r\nContent-Type: #{type}; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\n#{base64(s)}" }
    body = part.call("text/plain", text) + part.call("text/html", html) + "--#{b}--\r\n"
  else
    head += [["Content-Type", "text/plain; charset=utf-8"], ["Content-Transfer-Encoding", "base64"]]
    body = base64(text)
  end
  signed = head.select { |n, _| SIGNED.include?(n.downcase) }
  dkim = "v=1; a=rsa-sha256; c=relaxed/relaxed; d=#{DOMAIN}; s=#{SELECTOR}; t=#{Time.now.to_i}; " \
         "h=#{signed.map { |n, _| n.downcase }.join(":")}; bh=#{[OpenSSL::Digest::SHA256.digest(relaxed_body(body))].pack("m0")}; b="
  data = signed.map { |n, v| relaxed_header(n, v) + "\r\n" }.join + relaxed_header("DKIM-Signature", dkim)
  key = OpenSSL::PKey::RSA.new(File.read(path("dkim.key")))
  sig = [key.sign(OpenSSL::Digest::SHA256.new, data)].pack("m0")
  (["DKIM-Signature: #{dkim}#{sig}"] + head.map { |n, v| "#{n}: #{v}" }).join("\r\n") + "\r\n\r\n" + body
end

# Hand one mail to the reader's mail server: :sent, :later (a server asked
# to try again, or none answered) or :never (it refused the mail for good).
def deliver(to, msg)
  if OUTBOX
    File.write(File.join(OUTBOX, "#{Time.now.to_f}-#{to}.eml"), msg)
    return :sent
  end
  domain = to.split("@").last
  mxs = Resolv::DNS.open do |dns|
    dns.timeouts = 5
    dns.getresources(domain, Resolv::DNS::Resource::IN::MX).sort_by(&:preference).map { |m| m.exchange.to_s }
  end
  mxs = [domain] if mxs.empty?
  return :never if mxs == [""] # "MX 0 ." means the domain takes no mail
  last = nil
  mxs.first(3).each do |mx|
    tls = OpenSSL::SSL::SSLContext.new
    tls.verify_mode = OpenSSL::SSL::VERIFY_NONE # mail servers on port 25 often show no valid certificate
    smtp = Net::SMTP.new(mx, 25)
    smtp.open_timeout = 15
    smtp.read_timeout = 30
    smtp.enable_starttls_auto(tls)
    begin
      smtp.start(DOMAIN) { |s| s.send_message(msg, FROM, to) }
      return :sent
    rescue Net::SMTPFatalError, Net::SMTPSyntaxError => e
      log("refused #{to}: #{e.message.strip}")
      return :never
    rescue StandardError => e
      last = "#{mx}: #{e.class} #{e.message.strip}"
    end
  end
  log("later #{to}: #{last}")
  :later
end

def queue(to, msg)
  Dir.mkdir(path("queue"), 0o770) unless Dir.exist?(path("queue"))
  name = path("queue/#{Time.now.to_i}-#{SecureRandom.hex(4)}.json")
  File.write(name + ".tmp", JSON.generate("to" => to, "msg" => msg, "first" => Time.now.to_i))
  File.rename(name + ".tmp", name)
end

# --- The web side --------------------------------------------------------

def reply(status, body, type)
  print "Status: #{status}\r\nContent-Type: #{type}; charset=utf-8\r\n"
  print "Access-Control-Allow-Origin: *\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\n\r\n"
  print body
  exit
end

# A page in the blog's colours, light or dark as the reader's system is.
# Its first <p> is the message; the blog's footer script shows that alone.
def page(status, text, button = nil)
  form = button ? %(<form method="post"><button>#{button}</button></form>\n) : ""
  reply(status, <<~HTML, "text/html")
    <!doctype html>
    <html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
    <title>#{NAME} by mail</title>
    <style>
    :root { --bg: #{BG}; --fg: #{FG}; --accent: #{ACCENT}; color-scheme: light dark; }
    @media (prefers-color-scheme: dark) { :root { --bg: #{DARK_BG}; --fg: #{DARK_FG}; --accent: #{DARK_ACCENT}; } }
    body { background: var(--bg); color: var(--fg); font: 1.15rem/1.5 Charter, "Bitstream Charter", Georgia, serif;
           max-width: 34rem; margin: 4rem auto; padding: 0 1rem; }
    a { color: var(--accent); }
    button { font: inherit; color: var(--bg); background: var(--accent); border: 0; border-radius: 4px; padding: 0.4em 1em; cursor: pointer; }
    </style></head><body>
    <p>#{CGI.escapeHTML(text)}</p>
    #{form}<p><a href="#{SITE}/">#{NAME}</a></p>
    </body></html>
  HTML
end

# One sign-up per visitor every WAIT seconds. Visitors are kept only as a
# short hash, and only for that long.
def allowed?
  addr = ENV["REMOTE_ADDR"].to_s
  addr = addr.split(":").first(4).join(":") if addr.include?(":")
  key = Digest::SHA256.hexdigest("blogmail:#{addr}")[0, 16]
  now = Time.now.to_i
  File.open(path("recent.txt"), File::RDWR | File::CREAT, 0o660) do |f|
    f.flock(File::LOCK_EX)
    seen = f.read.lines.map(&:split).select { |_, t| now - t.to_i < WAIT }
    return false if seen.any? { |k, _| k == key }
    seen << [key, now.to_s]
    f.rewind
    f.truncate(0)
    f.write(seen.map { |k, t| "#{k} #{t}\n" }.join)
  end
  true
end

def signup
  len = ENV["CONTENT_LENGTH"].to_i
  page("413 Payload Too Large", "That is too long.") if len > 1000
  # A browser names the blog page the form is on; a bot posting here names none.
  page("403 Forbidden", "Sign up at the bottom of any page on #{NAME}.") unless ENV["HTTP_ORIGIN"] == SITE
  to = address(CGI.parse($stdin.read(len).to_s)["email"].first)
  page("400 Bad Request", "That does not look like a mail address.") unless to
  page("429 Too Many Requests", "Wait a moment, then try again.") unless allowed?
  now = Time.now.to_i
  # A reader who signs up again, or an address that got a link today,
  # gets the same answer and no new mail, so nobody can flood an inbox.
  got = if rows("readers.txt").any? { |_, a, _| a == to }
          nil
        else
          edit("pending.txt") do |list|
            list.reject! { |_, _, t| now - t.to_i > 7 * DAY }
            if list.any? { |_, a, t| a == to && now - t.to_i < DAY }
              nil
            elsif list.count { |_, _, t| now - t.to_i < 3600 } >= HOURLY
              :busy
            else
              (list << [SecureRandom.urlsafe_base64(18), to, now.to_s]).last.first
            end
          end
        end
  page("503 Service Unavailable", "Many sign-ups just now. Try again in an hour.") if got == :busy
  if got
    text = "Someone, maybe you, asked for a mail when a new post is up on #{NAME}.\n\n" \
           "To say yes, open this link:\n#{SELF}?c=#{got}\n\nIf it was not you, do nothing. No more mail comes.\n"
    msg = message(to, "Confirm: new posts from #{NAME} by mail", text)
    case deliver(to, msg)
    when :later then queue(to, msg)
    when :never
      edit("pending.txt") { |list| list.reject! { |t, _, _| t == got } }
      page("400 Bad Request", "Your mail server refused the mail. Check the address and try again.")
    end
    log("sign-up #{to}")
  end
  page("200 OK", "Check your mail and open the link in it. No mail within a few minutes? "\
                "Look in your spam folder and mark the mail as not spam. Then the link works, "\
                "and the mails about new posts come to your inbox.")
end

def confirm(tok)
  row = edit("pending.txt") { |list| list.delete(list.find { |t, _, _| t == tok }) }
  return false unless row
  edit("readers.txt") { |list| list << [tok, row[1], Time.now.to_i.to_s] unless list.any? { |_, a, _| a == row[1] } }
  log("reader #{row[1]}")
  true
end

def stop(tok)
  gone = edit("readers.txt") { |list| list.reject! { |t, _, _| t == tok } }
  log("stopped #{tok}") if gone
end

def serve
  q = CGI.parse(ENV["QUERY_STRING"].to_s)
  post = ENV["REQUEST_METHOD"] == "POST"
  if (t = token(q["c"].first))
    page("200 OK", "Get a short mail when a new post is up on #{NAME}?", "Yes, mail me") unless post
    page("200 OK", "Done. You get a mail when a new post is up.") if confirm(t)
    page("200 OK", "This link is old or used. Sign up again at the bottom of any page on #{NAME}.")
  elsif (t = token(q["u"].first))
    page("200 OK", "Stop the mails about new posts on #{NAME}?", "Stop the mails") unless post
    stop(t)
    page("200 OK", "Done. No more mails come.")
  elsif post
    signup
  else
    page("404 Not Found", "Nothing here.")
  end
end

# --- The sender -------------------------------------------------------------

def feed
  xml = if FEED.start_with?("http")
          res = Net::HTTP.get_response(URI(FEED))
          raise "feed: #{res.code}" unless res.is_a?(Net::HTTPSuccess)
          res.body
        else
          File.read(FEED)
        end
  items = REXML::Document.new(xml).get_elements("//item").map do |it|
    text = ->(n) { it.elements[n] ? it.elements[n].text.to_s : "" }
    { title: text.call("title"), link: text.call("link"), date: Time.rfc2822(text.call("pubDate")), html: text.call("description") }
  end
  raise "feed: no posts" if items.empty?
  items
end

# The post's picture, its title, its first paragraph as plain text, a
# link to it, and a link that stops the mails.
def post_mail(to, tok, item)
  pic = item[:html][/<img[^>]*\ssrc="([^"]+)"/, 1]
  pic = CGI.unescapeHTML(pic) if pic
  pic = SITE + pic if pic && pic.start_with?("/")
  para = item[:html].scan(%r{<p[^>]*>(.*?)</p>}m).map { |(p)| CGI.unescapeHTML(p.gsub(/<[^>]+>/, "")).gsub(/\s+/, " ").strip }
  para = para.find { |p| !p.empty? }.to_s
  para = para[0, 600].sub(/\s+\S*\z/, "") + " …" if para.length > 600
  unsub = "#{SELF}?u=#{tok}"
  link = item[:link]
  text = "#{item[:title]}\n\n#{para}\n\nRead it: #{link}\n\n-- \nYou get this mail when #{NAME} has a new post.\nStop them: #{unsub}\n"
  h = ->(s) { CGI.escapeHTML(s) }
  picture = pic ? %(<a href="#{h.call(link)}"><img src="#{h.call(pic)}" alt="" width="600" style="width:100%;height:auto;border-radius:6px"></a>) : ""
  html = <<~HTML
    <!doctype html><html><head><meta charset="utf-8"><meta name="color-scheme" content="light dark">
    <style>@media (prefers-color-scheme: dark) { body, .b { background: #{DARK_BG} !important; color: #{DARK_FG} !important; } a { color: #{DARK_ACCENT} !important; } }</style>
    </head><body class="b" style="margin:0;padding:24px;background:#{BG};color:#{FG};font:17px/1.5 Charter,Georgia,serif">
    <div style="max-width:600px;margin:0 auto">#{picture}
    <h1 style="font-size:26px;margin:20px 0 10px"><a href="#{h.call(link)}" style="color:#{ACCENT};text-decoration:none">#{h.call(item[:title])}</a></h1>
    <p>#{h.call(para)}</p>
    <p><a href="#{h.call(link)}" style="color:#{ACCENT}">Read the post</a></p>
    <p style="margin-top:32px;font-size:13px;color:#6b675f">You get this mail when #{NAME} has a new post.
    <a href="#{h.call(unsub)}" style="color:#6b675f">Stop them</a>.</p>
    </div></body></html>
  HTML
  message(to, item[:title], text, html, unsub)
end

def new_posts
  items = feed
  sent = path("sent.txt")
  unless File.exist?(sent)
    File.write(sent, items.map { |i| i[:link] + "\n" }.join)
    log("first run: #{items.size} posts noted, none mailed")
    return
  end
  done = File.readlines(sent, chomp: true)
  readers = rows("readers.txt")
  items.reject { |i| done.include?(i[:link]) }.reverse_each do |i|
    File.open(sent, "a") { |f| f.puts(i[:link]) } # noted first: a crash may lose a mail, never send one twice
    next log("old, not mailed: #{i[:link]}") if Time.now - i[:date] > FRESH
    readers.each { |t, to, _| queue(to, post_mail(to, t, i)) }
    log("post #{i[:link]}: #{readers.size} mails")
  end
end

def send_queue
  Dir.glob(path("queue/*.json")).sort.each do |name|
    m = JSON.parse(File.read(name))
    r = deliver(m["to"], m["msg"])
    next if r == :later && Time.now.to_i - m["first"] < FRESH
    log("gave up #{m["to"]}") if r == :later
    File.delete(name)
  end
end

def make_key
  key = path("dkim.key")
  File.write(key, OpenSSL::PKey::RSA.new(2048).to_pem) unless File.exist?(key)
  File.chmod(0o640, key)
  public = OpenSSL::PKey::RSA.new(File.read(key)).public_key.to_der
  puts "#{SELECTOR}._domainkey.#{DOMAIN} TXT", "v=DKIM1; k=rsa; p=#{[public].pack("m0")}"
end

case ARGV.first
when "send"
  File.open(path("send.lock"), File::RDWR | File::CREAT, 0o660) do |lock|
    exit unless lock.flock(File::LOCK_EX | File::LOCK_NB)
    begin
      new_posts
    rescue StandardError => e
      log("feed failed: #{e.class} #{e.message}")
    end
    send_queue
  end
when "key"
  make_key
else
  abort "Run as a CGI script, or as: follow.rb send | follow.rb key" unless ENV["GATEWAY_INTERFACE"]
  begin
    serve
  rescue StandardError => e
    warn "follow: #{e.class}: #{e.message}"
    page("500 Internal Server Error", "Something broke. Try again later.")
  end
end
