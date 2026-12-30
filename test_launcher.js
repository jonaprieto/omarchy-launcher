const assert = require("node:assert")
const { execFileSync } = require("node:child_process")
const fs = require("node:fs")
const os = require("node:os")
const path = require("node:path")
const L = require("./Launcher.js")

for (const [text, result] of [
  ["2 * (3 + 4)", "14"], ["=10*10", "100"], ["3 × 4", "12"], ["3x4", "12"], ["8 ÷ 2", "4"], ["2**3", "8"],
  ["2(3+4)", "14"], ["-2^2", "-4"], ["2^3^2", "512"], ["7 % 4", "3"], ["0.1+0.2", "0.3"], ["10-2-3", "5"],
  ["42", null], ["1/0", null], ["2+", null], ["(1+2", null], ["firefox", null], ["", null], ["alert(1)", null], ["x", null]
]) assert.strictEqual(L.arithmetic(text), result, text)

for (const [text, url] of [
  ["github.com", "https://github.com"], ["github.com/jonaprieto", "https://github.com/jonaprieto"],
  ["http://a.b/c?d=1", "http://a.b/c?d=1"], ["www.lean-lang.org", "https://www.lean-lang.org"],
  ["localhost:3000", "http://localhost:3000"], ["notes.md", null], ["main.py", null], ["research/tesela", null],
  ["1.5/2", null], ["two words.com", null], ["javascript:alert(1)", null], [".com", null]
]) assert.strictEqual(L.address(text), url, text)

assert(L.fuzzy("frfx", "Firefox"))
assert(L.fuzzy("vsc", "Visual Studio Code"))
assert(L.fuzzy("code studio", "Visual Studio Code"))
assert(!L.fuzzy("frfx", "Force refresh the box"))
assert(!L.fuzzy("zed", "Firefox"))

assert.strictEqual(L.request("ab"), null)
assert.strictEqual(L.request("2+2"), null)
assert.deepStrictEqual(L.request("notes"), { kind: "all", text: "notes" })
assert.deepStrictEqual(L.request("web "), { kind: "pages", text: "" })
assert.strictEqual(L.pageQuery("website"), null)

const files = L.foundRows("file\ta/it's <b>.txt\nfile\tb/\n", "/h", { kind: "all", text: "x" })
assert.strictEqual(files[0].label, "it's <b>.txt")
assert.strictEqual(files[0].description, "~/a")
assert.deepStrictEqual(files[1].argv, ["xdg-open", "/h/b/"])
assert.strictEqual(L.stillMatching(files, { kind: "all", text: "txt" }).length, 1)
assert.strictEqual(L.stillMatching(files, { kind: "pages", text: "txt" }).length, 0)
assert.strictEqual(L.foundRows("page\tx\tjavascript:alert(1)\npage\tLean\thttps://lean-lang.org\npage\tSign in\thttps://a.b/?next=lean\n", "/h", { kind: "pages", text: "lean" }).length, 1)

const mixed = L.foundRows([...Array(9)].map((_, i) => `file\tf${i}`).concat([...Array(8)].map((_, i) => `page\tp${i}\thttps://p/${i}`)).join("\n"), "/h", { kind: "all", text: "p" })
assert.deepStrictEqual(mixed.sort((a, b) => a.score - b.score).map(row => row.label),
  ["f0", "f1", "f2", "f3", "f4", "f5", "p0", "p1", "p2", "p3", "p4", "f6", "f7", "f8"])

const old = { kind: "page", line: "Old title\thttps://lean-lang.org" }
const report = { kind: "file", line: "papers/budget report.pdf" }
let recent = L.remember(L.remember(L.remember([], old), report), { kind: "page", line: "Lean\thttps://lean-lang.org" })
assert.deepStrictEqual(recent.map(origin => origin.line), ["Lean\thttps://lean-lang.org", report.line])
assert(L.recentBoost(recent, old) > L.recentBoost(recent, report))
assert.strictEqual(L.recentBoost(recent, { kind: "app", line: "apps.x" }), 0)
assert.deepStrictEqual(L.recentRows(recent, "bdgt", "/h").map(row => row.label), ["budget report.pdf"])
assert.deepStrictEqual(L.recentRows(recent, "web ", "/h").map(row => row.label), ["Lean"])
assert.deepStrictEqual(L.recentRows(recent, "", "/h"), [])
assert.strictEqual(L.unique(L.recentRows(recent, "lean", "/h").concat(L.foundRows("page\tLean\thttps://lean-lang.org", "/h", { kind: "all", text: "lean" }))).length, 1)
assert.deepStrictEqual(L.parseRecent("{broken"), [])
assert.deepStrictEqual(L.parseRecent('[null,{"kind":"x","line":"y"},{"kind":"app","line":"apps.z"}]'), [{ kind: "app", line: "apps.z" }])

const home = fs.mkdtempSync(path.join(os.tmpdir(), "launcher-"))
try {
  fs.mkdirSync(path.join(home, "papers"))
  fs.mkdirSync(path.join(home, ".hide"))
  for (const file of ["papers/budget report.pdf", ".hide/budget.txt", "$(touch owned)"]) fs.writeFileSync(path.join(home, file), "")
  const search = (kind, ...query) => execFileSync("bash", [path.join(__dirname, "search.sh"), kind, ...query],
    { env: { ...process.env, HOME: home, XDG_RUNTIME_DIR: path.join(home, ".run"), XDG_CONFIG_HOME: path.join(home, "config") }, encoding: "utf8" }).split("\n").filter(Boolean)
  assert.deepStrictEqual(search("all", "report bdgt"), ["file\tpapers/budget report.pdf"])
  assert.deepStrictEqual(search("all", ".hide budget"), ["file\t.hide/budget.txt"])
  assert.deepStrictEqual(search("all", "$(touch owned)"), ["file\t$(touch owned)"])
  assert(!fs.existsSync(path.join(home, "owned")))

  assert.deepStrictEqual(search("refresh", "papers", "nope"), ["nope"])

  const profile = path.join(home, "config/google-chrome/Default")
  fs.mkdirSync(profile, { recursive: true })
  execFileSync("sqlite3", [path.join(profile, "History"), `create table urls (title, url, last_visit_time, hidden);
    insert into urls values ('Lean', 'https://lean-lang.org/', 1, 0), ('Lean docs', 'https://lean-lang.org/doc', 2, 0), ('Secret lean', 'https://x.y/', 3, 1);`])
  search("refresh")
  assert.deepStrictEqual(search("pages", "lean"), ["page\tLean docs\thttps://lean-lang.org/doc", "page\tLean\thttps://lean-lang.org/"])
  assert.deepStrictEqual(search("all", "lndcs"), ["page\tLean docs\thttps://lean-lang.org/doc"])
} finally {
  fs.rmSync(home, { recursive: true })
}
console.log("ok")
