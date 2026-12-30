import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jonaprieto.launcher"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView { id: manifestFile; path: String(Qt.resolvedUrl("manifest.json")).replace(/^file:\/\//, ""); blockLoading: true }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\ue900"
    fontFamily: "omarchy"
    tooltipText: strings.t("tooltip").arg(JSON.parse(manifestFile.text() || "{}").version || "")
    onPressed: function(button) {
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
}
