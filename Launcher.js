var DOMAINS = " com org net edu gov io dev app ai co me info xyz eu es de uk fr us ca mx ar cl pe br it pt nl be ch at se no dk fi pl jp cn in au nz ie tv fm gg "

var RECENT_LIMIT = 200
var FILES_BEFORE_PAGES = 6
var PAGES_AMONG_FILES = 5

function arithmetic(text) {
  var s = String(text).replace(/\s+/g, "").replace(/^=/, "")
    .replace(/\*\*/g, "^").replace(/[×xX]/g, "*").replace(/÷/g, "/").replace(/−/g, "-")
  var at = 0

  function eat(operators) {
    return at < s.length && operators.indexOf(s[at]) >= 0 ? s[at++] : ""
  }
  function primary() {
    if (eat("(")) {
      var inner = sum()
      return eat(")") ? inner : NaN
    }
    var digits = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(at))
    if (!digits) return NaN
    at += digits[0].length
    return Number(digits[0])
  }
  function unary() {
    if (eat("-")) return -unary()
    if (eat("+")) return unary()
    var base = primary()
    return eat("^") ? Math.pow(base, unary()) : base
  }
  function product() {
    var value = unary()
    while (at < s.length) {
      var operator = s[at] === "(" ? "*" : eat("*/%")
      if (!operator) break
      var right = unary()
      value = operator === "*" ? value * right : operator === "/" ? value / right : value % right
    }
    return value
  }
  function sum() {
    var value = product()
    for (var operator = eat("+-"); operator; operator = eat("+-")) {
      var right = product()
      value = operator === "+" ? value + right : value - right
    }
    return value
  }

  if (!s || s.length > 200 || /^[\d.]+$/.test(s)) return null
  var result = sum()
  return at === s.length && isFinite(result) ? String(Number(result.toPrecision(12))) : null
}

function address(text) {
  var parts = /^(https?:\/\/)?([^\s\/?#:@]+)(:\d+)?([\/?#]\S*)?$/i.exec(String(text).trim())
  if (!parts) return null
  var labels = parts[2].toLowerCase().split(".")
  var top = labels[labels.length - 1]
  var url = (parts[1] || "https://") + parts[2] + (parts[3] || "") + (parts[4] || "")
  if (parts[2].toLowerCase() === "localhost") return parts[1] ? url : "http://" + url.slice(8)
  if (labels.length < 2 || labels.indexOf("") >= 0) return null
  if (parts[1]) return url
  if (!/^[a-z]{2,}$/.test(top)) return null
  return labels[0] === "www" || parts[4] || DOMAINS.indexOf(" " + top + " ") >= 0 ? url : null
}

function pageQuery(text) {
  var match = /^\s*web\s(.*)$/i.exec(String(text))
  return match ? match[1].trim() : null
}

function request(text) {
  var pages = pageQuery(text)
  if (pages !== null) return { kind: "pages", text: pages }
  var query = String(text).trim()
  return query.length >= 3 && arithmetic(query) === null ? { kind: "all", text: query } : null
}

function wordStart(text, index) {
  return index === 0 || !/[\p{L}\d]/u.test(text[index - 1])
}

function fuzzyWord(word, text) {
  var initials = ""
  for (var i = 0; i < text.length; i++) if (wordStart(text, i)) initials += text[i]
  if (word.length >= 2 && initials.indexOf(word) >= 0) return true
  if (word.length < 3) return text.indexOf(word) >= 0

  for (var start = 0; start < text.length; start++) {
    if (text[start] !== word[0] || !wordStart(text, start)) continue
    var at = start
    for (var j = 1; j < word.length && at >= 0; j++) at = text.indexOf(word[j], at + 1)
    if (at >= 0 && at - start < word.length * 2) return true
  }
  return false
}

function fuzzy(query, label) {
  var text = String(label).toLowerCase()
  var words = String(query).toLowerCase().trim().split(/\s+/)
  return words.every(function(word) { return text.indexOf(word) >= 0 || fuzzyWord(word, text) })
}

function instantRows(query) {
  var pages = pageQuery(query)
  var result = pages === null ? arithmetic(query) : null
  if (result !== null) {
    return [{ id: "launcher.math", parent: "root", icon: "󰃬", label: "= " + result, hint: "copy", argv: ["wl-copy", "--", result], score: -1e12 }]
  }
  var url = address(pages === null ? query : pages)
  return url ? [{ id: "launcher.address", parent: "root", icon: "󰖟", label: url, hint: "open", argv: ["xdg-open", url], score: -1e12, origin: { kind: "page", line: url + "\t" + url } }] : []
}

function openable(origin, home) {
  var row = origin.kind === "page" ? pageRow(origin.line) : origin.kind === "file" ? fileRow(origin.line, home) : null
  if (!row) return null
  row.id = "launcher." + originKey(origin)
  row.parent = "launcher"
  row.origin = origin
  return row
}

function fileRow(path, home) {
  var folder = path.slice(-1) === "/"
  var parts = (folder ? path.slice(0, -1) : path).split("/")
  var name = parts.pop()
  return {
    icon: folder ? "󰉋" : "󰈔",
    label: name,
    description: ["~"].concat(parts).join("/"),
    search: path,
    argv: ["xdg-open", home + "/" + path]
  }
}

function pageRow(line) {
  var tab = line.indexOf("\t")
  var url = line.slice(tab + 1)
  if (tab < 0 || !/^https?:\/\//.test(url)) return null
  return { icon: "󰖟", label: line.slice(0, tab) || url, description: url, search: line.slice(0, tab) + " " + url.replace(/^https?:\/\/|[?#].*$/g, ""), argv: ["xdg-open", url] }
}

function foundRows(output, home, wanted) {
  var files = 0
  var pages = 0
  return String(output).split("\n").map(function(record) {
    var tab = record.indexOf("\t")
    var origin = { kind: record.slice(0, tab), line: record.slice(tab + 1) }
    var row = tab > 0 ? openable(origin, home) : null
    if (!row) return null
    if (origin.kind === "page" && (!fuzzy(wanted.text, row.search) || (wanted.kind === "all" && pages === PAGES_AMONG_FILES))) return null
    if (origin.kind === "page") row.score = 1e12 + FILES_BEFORE_PAGES + pages++
    else row.score = 1e12 + files + (files++ < FILES_BEFORE_PAGES ? 0 : PAGES_AMONG_FILES)
    return row
  }).filter(Boolean)
}

function stillMatching(rows, wanted) {
  var words = wanted.text.toLowerCase().split(/\s+/)
  return rows.filter(function(row) {
    var text = row.search.toLowerCase()
    return (wanted.kind === "all" || row.origin.kind === "page") && words.every(function(word) {
      var at = -1
      for (var i = 0; i < word.length; i++) {
        at = text.indexOf(word[i], at + 1)
        if (at < 0) return false
      }
      return true
    })
  })
}

function originKey(origin) {
  return origin.kind + ":" + (origin.kind === "page" ? origin.line.slice(origin.line.indexOf("\t") + 1) : origin.line)
}

function parseRecent(raw) {
  try {
    var parsed = JSON.parse(raw)
    return Array.isArray(parsed) ? parsed.filter(function(origin) {
      return origin && ["app", "file", "page"].indexOf(origin.kind) >= 0 && typeof origin.line === "string"
    }).slice(0, RECENT_LIMIT) : []
  } catch (e) {
    return []
  }
}

function remember(recent, origin) {
  return [origin].concat(recent.filter(function(old) { return originKey(old) !== originKey(origin) })).slice(0, RECENT_LIMIT)
}

function recentBoost(recent, origin) {
  var key = originKey(origin)
  var rank = recent.findIndex(function(old) { return originKey(old) === key })
  return rank < 0 ? 0 : 25e7 * (1 - rank / RECENT_LIMIT)
}

function recentRows(recent, query, home) {
  var pages = pageQuery(query)
  var text = pages === null ? String(query).trim() : pages
  if (!text && pages === null) return []
  return recent.map(function(origin) { return pages !== null && origin.kind !== "page" ? null : openable(origin, home) })
    .filter(function(row) { return row && fuzzy(text, row.search) })
}

function unique(rows) {
  var seen = {}
  return rows.filter(function(row) {
    var key = row.argv.join("\n")
    if (seen[key]) return false
    seen[key] = true
    return true
  })
}

function parsePreview(output) {
  var parts = /^(\w+)\n(\d+)\n(\d+)\n([\s\S]*)$/.exec(String(output))
  return parts ? { kind: parts[1], bytes: Number(parts[2]), modified: Number(parts[3]) * 1000, body: parts[4] } : null
}

function safeMarkdown(text) {
  return String(text).replace(/!\[([^\]]*)\]\([^)]*\)/g, "$1").replace(/!(?=\[)/g, "").replace(/<(?=[a-z\/!?])/gi, "<\u200b")
}

function parsePalette(toml) {
  var names = ["", "red", "green", "yellow", "blue", "magenta", "cyan", "", "muted", "bright_red", "bright_green", "bright_yellow", "bright_blue", "bright_magenta", "bright_cyan", ""]
  var colors = {}
  String(toml).replace(/^(\w+)\s*=\s*"(#[0-9a-f]{6})"/gim, function(line, name, color) { colors[name] = color })
  return names.map(function(name) { return colors[name] || "" })
}

function ansiColor(codes, palette, current) {
  for (var i = 0; i < codes.length; i++) {
    var code = Number(codes[i])
    if (code === 0 || code === 39) current = ""
    else if (code >= 30 && code <= 37) current = palette[code - 30] || ""
    else if (code >= 90 && code <= 97) current = palette[code - 82] || ""
    else if (code === 38 || code === 48) {
      if (code === 38 && codes[i + 1] === "5") current = palette[codes[i + 2]] || ""
      i += codes[i + 1] === "5" ? 2 : 4
    }
  }
  return current
}

function styledCode(text, palette) {
  var color = ""
  return String(text).split(/(\x1b\[[\d;]*m)/).map(function(piece) {
    var codes = /^\x1b\[([\d;]*)m$/.exec(piece)
    if (codes) {
      color = ansiColor(codes[1].split(";"), palette, color)
      return ""
    }
    var safe = piece.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;").replace(/\r?\n/g, "<br>")
    return color && safe ? '<font color="' + color + '">' + safe + "</font>" : safe
  }).join("")
}

if (typeof module !== "undefined") {
  module.exports = { arithmetic, address, pageQuery, request, fuzzy, instantRows, foundRows, stillMatching, parseRecent, remember, recentBoost, recentRows, unique, parsePreview, safeMarkdown, parsePalette, styledCode }
}
