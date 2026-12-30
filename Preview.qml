import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui
import "Launcher.js" as Logic

BorderSurface {
  id: pane

  property var menu: null
  property Item field: null
  property bool open: false
  property var row: null
  property string path: ""
  property var file: null
  property var palette: ({})
  readonly property Item card: cardAround(field)
  readonly property int gap: Commons.Style.gapsOut
  readonly property string kind: file ? file.kind : ""

  function cardAround(item) {
    while (item && item.borderSpec === undefined) item = item.parent
    return item
  }

  function load() {
    if (reader.running || !path) return
    reader.path = path
    reader.command = ["bash", String(Qt.resolvedUrl("preview.sh")).replace(/^file:\/\//, ""), path]
    reader.running = true
  }

  function details() {
    if (!path) return row ? row.detail : ""
    if (!file) return ""
    var locale = Qt.locale(Commons.I18n.formatLocale)
    var date = new Date(file.modified).toLocaleDateString(locale, Locale.ShortFormat)
    return kind === "folder" ? date : locale.formattedDataSize(file.bytes) + " · " + date
  }

  onCardChanged: {
    if (!card) return
    parent = card.parent
    card.anchors.horizontalCenterOffset = Qt.binding(function() { return pane.visible ? -(pane.width + pane.gap) / 2 : 0 })
  }
  onPathChanged: {
    file = null
    scroll.contentY = 0
    load()
  }
  onOpenChanged: menu.disarmPointer()

  visible: card !== null && open
  anchors.left: card ? card.right : undefined
  anchors.leftMargin: gap
  y: card ? card.y : 0
  width: card ? Math.min(Commons.Style.space(640), card.parent.width - card.width - gap * 3) : 0
  height: card ? Math.min(card.parent.height - y - gap, Math.max(card.height, Commons.Style.space(560))) : 0
  radius: menu.cornerRadius
  color: menu.background
  borderSpec: menu.borderSpec
  padding: menu.contentMargin

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  Column {
    id: header
    x: pane.contentLeftInset
    y: pane.contentTopInset
    width: pane.width - pane.contentLeftInset - pane.contentRightInset
    spacing: Commons.Style.spacing.xs

    Text {
      textFormat: Text.PlainText
      width: parent.width
      text: pane.row ? pane.row.label : ""
      color: pane.menu.foreground
      font.family: pane.menu.fontFamily
      font.pixelSize: Commons.Style.font.title
      elide: Text.ElideMiddle
    }
    Text {
      textFormat: Text.PlainText
      width: parent.width
      text: pane.details()
      elide: Text.ElideRight
      color: pane.menu.foreground
      opacity: 0.58
      font.family: pane.menu.fontFamily
      font.pixelSize: Commons.Style.font.caption
    }
  }

  Item {
    id: content
    anchors.fill: parent
    anchors.topMargin: header.y + header.height + pane.menu.contentSpacing
    anchors.leftMargin: pane.contentLeftInset
    anchors.rightMargin: pane.contentRightInset
    anchors.bottomMargin: pane.contentBottomInset

    Image {
      id: picture
      anchors.fill: parent
      visible: pane.kind === "image"
      source: visible ? "file://" + pane.file.body.split("/").map(encodeURIComponent).join("/") : ""
      sourceSize: Qt.size(1600, 1600)
      fillMode: Image.PreserveAspectFit
      verticalAlignment: Image.AlignTop
      asynchronous: true
      autoTransform: true
      cache: false
    }

    Flickable {
      id: scroll
      anchors.fill: parent
      visible: ["code", "markdown", "folder"].indexOf(pane.kind) >= 0
      clip: true
      contentHeight: body.implicitHeight
      boundsBehavior: Flickable.StopAtBounds

      Text {
        id: body
        width: scroll.width
        textFormat: pane.kind === "markdown" ? Text.MarkdownText : pane.kind === "code" ? Text.StyledText : Text.PlainText
        text: !scroll.visible ? "" : pane.kind === "markdown" ? Logic.safeMarkdown(pane.file.body) : pane.kind === "code" ? Logic.styledCode(pane.file.body, pane.palette) : pane.file.body
        wrapMode: pane.kind === "markdown" ? Text.Wrap : Text.NoWrap
        color: pane.menu.foreground
        linkColor: pane.menu.selectedText
        font.family: pane.menu.fontFamily
        font.pixelSize: Commons.Style.font.body
      }
    }

    Text {
      textFormat: Text.PlainText
      anchors.centerIn: parent
      visible: !pane.path || pane.kind === "other" || picture.status === Image.Error
      text: strings.t("noPreview")
      color: pane.menu.foreground
      opacity: 0.58
      font.family: pane.menu.fontFamily
      font.pixelSize: Commons.Style.font.body
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    path: Commons.Color.currentThemePath + "/colors.toml"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: pane.palette = Logic.parsePalette(text())
  }

  Process {
    id: reader
    property string path: ""
    stdout: StdioCollector {
      onStreamFinished: if (reader.path === pane.path) pane.file = Logic.parsePreview(text) || { kind: "other", bytes: 0, modified: 0, body: "" }
    }
    onRunningChanged: if (!running && path !== pane.path) pane.load()
  }
}
