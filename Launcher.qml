import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "file:///usr/share/omarchy/shell/plugins/menu" as Stock
import "file:///usr/share/omarchy/shell/plugins/menu/MenuModel.js" as MenuModel
import "Launcher.js" as Logic

Stock.Menu {
  id: launcher

  readonly property string searchScript: String(Qt.resolvedUrl("search.sh")).replace(/^file:\/\//, "")
  property var wanted: null
  property var found: []
  property var recent: []
  readonly property string home: Quickshell.env("HOME")
  property bool moving: false
  property bool previewing: false
  readonly property var selectedRow: opened && !dmenuActive && displayRows[selectedIndex] || null
  readonly property string selectedFile: {
    var origin = selectedRow && items[selectedRow.itemId] ? items[selectedRow.itemId].origin : null
    return origin && origin.kind === "file" ? home + "/" + origin.line : ""
  }

  cardWidth: Commons.Style.space(dmenuActive ? dmenuWidth : activeMenu === "root" || wideMenus[activeMenu] === true ? 520 : 300)

  function parentPathFor(id) {
    var entry = launcher.items[id]
    return entry && entry.providerMenu === "launcher" ? entry.description : MenuModel.parentPathFor(launcher.items, id)
  }

  function matchesQuery(entry, query) {
    if (entry.providerMenu === "launcher") return true
    if (Logic.pageQuery(query) !== null) return false
    var visible = launcher.isVisible(entry) && !launcher.isDisabled(entry)
    return MenuModel.matchesQuery(entry, query, visible) || (visible && Logic.fuzzy(query, entry.label))
  }

  function searchScore(entry, query) {
    if (entry.launcherScore !== undefined) return entry.launcherScore
    var origin = entry.origin || { kind: "app", line: entry.id }
    var score = MenuModel.searchScore(launcher.items, entry, query) - Logic.recentBoost(launcher.recent, origin)
    return entry.origin || MenuModel.matchesQuery(entry, query, true) ? score : score + 1e10
  }

  function showRows(query) {
    var rows = Logic.unique(Logic.instantRows(query).concat(Logic.recentRows(launcher.recent, query, launcher.home), launcher.found)).map(function(row) {
      var entry = MenuModel.normalizeItem(row.id, {
        parent: row.parent,
        icon: row.icon,
        label: row.label,
        description: row.hint ? strings.t(row.hint) : row.description,
        action: row.argv.map(Commons.Util.shellQuote).join(" ")
      })
      entry.launcherScore = row.score
      entry.origin = row.origin
      return entry
    })
    var merged = MenuModel.swapProviderRows(launcher.items, launcher.itemOrder, "launcher", rows)
    launcher.items = merged.items
    launcher.itemOrder = merged.itemOrder
  }

  function startSearch() {
    if (search.running || !launcher.wanted) return
    search.request = launcher.wanted
    search.command = ["bash", launcher.searchScript, search.request.kind, search.request.text]
    search.running = true
  }

  function saveRecent(next) {
    launcher.recent = next
    recentFile.setText(JSON.stringify(next))
  }

  onApplySerialChanged: {
    var row = dmenuActive ? null : displayRows[selectedIndex]
    var entry = row ? items[row.itemId] : null
    var origin = entry ? entry.origin || (entry.kind === "app" ? { kind: "app", line: entry.id } : null) : null
    if (origin) saveRecent(Logic.remember(recent, origin))
  }

  onOpenedChanged: {
    moving = previewing = false
    if (!opened || refreshLists.running) return
    var files = recent.filter(function(origin) { return origin.kind === "file" }).map(function(origin) { return origin.line })
    refreshLists.command = ["bash", searchScript, "refresh"].concat(files)
    refreshLists.running = true
  }

  onFilterTextChanged: {
    moving = previewing = false
    if (dmenuActive) return
    var query = activeMenu === "root" ? filterText.trim() : ""
    wanted = Logic.request(activeMenu === "root" ? filterText : "")
    found = wanted ? Logic.stillMatching(found, wanted) : []
    showRows(query)
    if (wanted) pause.restart()
    else pause.stop()
  }

  NavigationKeys { id: keys; menu: launcher }

  Preview { menu: launcher; field: keys.field; open: launcher.previewing; row: launcher.selectedRow; path: open ? launcher.selectedFile : "" }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Timer { id: pause; interval: 100; onTriggered: launcher.startSearch() }

  Process {
    id: search
    property var request: null
    stdout: StdioCollector {
      onStreamFinished: {
        if (!launcher.opened || launcher.wanted !== search.request) return
        launcher.found = Logic.foundRows(text, launcher.home, search.request)
        launcher.showRows(launcher.filterText.trim())
        launcher.rebuildDisplay()
      }
    }
    onRunningChanged: if (!running && launcher.wanted !== request && !pause.running) launcher.startSearch()
  }

  FileView {
    id: recentFile
    path: launcher.home + "/.local/state/omarchy/launcher-recent.json"
    printErrors: false
    onLoaded: launcher.recent = Logic.parseRecent(text())
  }

  Process {
    id: refreshLists
    stdout: StdioCollector {
      onStreamFinished: {
        var gone = text.split("\n").filter(Boolean)
        if (gone.length === 0) return
        launcher.saveRecent(launcher.recent.filter(function(origin) { return origin.kind !== "file" || gone.indexOf(origin.line) < 0 }))
      }
    }
  }
}
