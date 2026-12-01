// Tests for the comment box on a post, in a hidden Chromium. The built
// site (_site) is served on localhost, and every request to isene.com is
// answered here: comments.rb runs on a scratch folder, the rest is dropped.
// Nothing reaches the live site. Needs node, playwright and ruby.
//
//   python3 build.py && node comments/page-test.js
//   SHOTS=/tmp/x node comments/page-test.js   also saves the box, light and dark
const http = require("http"), fs = require("fs"), os = require("os"), path = require("path");
const { spawnSync } = require("child_process");
const { chromium } = require("playwright");

const site = path.join(__dirname, "..", "_site");
const data = fs.mkdtempSync(path.join(os.tmpdir(), "comments-test-"));
const POST = "2026/09/The-Identity-Shock";
let fail = 0;
const check = (what, ok, got) => {
  console.log((ok ? "ok   " : "FAIL ") + what + (ok ? "" : ": " + JSON.stringify(got)));
  if (!ok) fail = 1;
};
fs.writeFileSync(path.join(data, "comments-" + POST.replace(/\//g, "-") + ".txt"),
  JSON.stringify({ t: 1760000000, n: "Alice", c: "First.\nSecond line, <b>not bold</b>." }) + "\n");

const TYPES = { ".html": "text/html", ".css": "text/css", ".js": "text/javascript", ".png": "image/png", ".jpg": "image/jpeg" };
const server = http.createServer((req, res) => {
  const f = path.join(site, decodeURIComponent(new URL(req.url, "http://x").pathname));
  if (!f.startsWith(site) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { "Content-Type": TYPES[path.extname(f)] || "application/octet-stream" });
  fs.createReadStream(f).pipe(res);
});

(async () => {
  await new Promise(r => server.listen(0, "127.0.0.1", r));
  const base = "http://127.0.0.1:" + server.address().port;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 900, height: 900 } });
  let calls = 0;
  await page.route(/^https?:\/\/(?!127\.0\.0\.1)/, async route => {
    const req = route.request(), u = new URL(req.url());
    if (u.host !== "isene.com" || u.pathname !== "/cgi-bin/comments.rb") return route.abort();
    calls++;
    const body = req.postDataBuffer() || Buffer.alloc(0);
    const out = spawnSync("ruby", [path.join(__dirname, "comments.rb")], { input: body, env: {
      PATH: "/usr/bin:/bin", BLOG_COMMENTS: data, BLOG_SITE: site, REQUEST_METHOD: req.method(),
      QUERY_STRING: u.search.slice(1), REMOTE_ADDR: "10.0.0.1", CONTENT_LENGTH: String(body.length) } }).stdout.toString();
    route.fulfill({ status: parseInt(out.slice(8, 11)), headers: { "Access-Control-Allow-Origin": "*" },
      contentType: out.match(/Content-Type: ([^\r]+)/)[1], body: out.slice(out.indexOf("\r\n\r\n") + 4) });
  });

  await page.goto(base + "/" + POST + ".html");
  await page.waitForTimeout(500);
  check("no request until the box comes near", calls === 0, calls);
  await page.evaluate(() => { window.same = 1; document.getElementById("comments").scrollIntoView(); });
  await page.waitForSelector("#comments li");
  const first = await page.$$eval("#comments li", l => l.map(x => x.innerText));
  check("the kept comment shows", first.length === 1 && first[0].startsWith("Alice"), first);
  check("HTML in a comment shows as text", first[0].includes("<b>not bold</b>"), first);

  await page.fill("#comments input", "Bob");
  await page.fill("#comments textarea", "Nice post.\nTwo lines.");
  await page.click("#comments button");
  await page.waitForFunction(() => document.querySelectorAll("#comments li").length === 2);
  const out = await page.$eval("#comments output", o => o.textContent);
  check("a sent comment shows at once", out === "Thanks.", out);
  check("the text box empties", (await page.inputValue("#comments textarea")) === "");
  check("the page did not reload", await page.evaluate(() => window.same === 1));
  const second = await page.$$eval("#comments li", l => l[1].innerText);
  check("its name and both lines show", /^Bob\b/.test(second) && second.includes("Nice post.\nTwo lines."), second);

  await page.fill("#comments textarea", "Again.");
  await page.click("#comments button");
  await page.waitForFunction(() => document.querySelector("#comments output").textContent !== "Thanks.");
  const wait = await page.$eval("#comments output", o => o.textContent);
  check("a second comment within 30 seconds is turned away", wait.startsWith("One comment every 30 seconds"), wait);

  if (process.env.SHOTS) {
    fs.mkdirSync(process.env.SHOTS, { recursive: true });
    for (const theme of ["light", "dark"]) {
      await page.evaluate(t => document.documentElement.setAttribute("data-theme", t), theme);
      await page.locator("#comments").screenshot({ path: path.join(process.env.SHOTS, theme + ".png") });
    }
  }
  await browser.close();
  server.close();
  fs.rmSync(data, { recursive: true });
  process.exit(fail);
})();
