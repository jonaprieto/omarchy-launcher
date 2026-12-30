import QtQuick
import QtTest
import "file:///usr/share/omarchy/shell/Ui" as Stock

Item {
  id: menu
  width: 200
  height: 50

  property bool dmenuActive: false
  property bool cursorActive: true
  property bool swallow: false
  property bool deleteConfirmOpen: false
  property bool moving: false
  property bool previewing: false
  property string selectedFile: "/a"
  property int selectedIndex: 3
  property int clears: 0
  property string filterText: ""
  property var calls: []
  function select(delta) { calls.push("select " + delta) }
  function goBack() { calls.push("back") }
  function activateIndex(index) { calls.push("open " + index) }
  function settleCursor() { calls.push("settle") }

  Item {
    id: catcher
    Keys.onPressed: function(event) {
      if (menu.swallow) event.accepted = true
      else if (event.key === Qt.Key_U && menu.filterText) { menu.clears++; event.accepted = true }
      else if (event.key === Qt.Key_Down) { menu.select(1); event.accepted = true }
    }
  }

  Item { anchors.fill: parent; Stock.FilterInput { id: input; anchors.fill: parent; keyHandler: catcher } }

  NavigationKeys { menu: menu }

  TestCase {
    name: "NavigationKeys"
    when: windowShown

    function initTestCase() { input.forceActiveFocus() }
    function init() { menu.calls = []; menu.clears = 0; menu.swallow = menu.deleteConfirmOpen = menu.moving = menu.previewing = false; menu.selectedFile = "/a"; menu.cursorActive = true; menu.filterText = input.text = "" }
    function press(letters) { for (var i = 0; i < letters.length; i++) keyClick(letters[i], Qt.ControlModifier) }

    function test_moves() {
      press("jkduhl")
      compare(menu.calls, ["select 1", "select -1", "select 6", "select -6", "back", "open 3"])
      compare(input.text, "")
    }
    function test_with_text() {
      menu.filterText = input.text = "abc"
      press("jkdu")
      compare(menu.calls, ["select 1", "select -1", "select 6"])
      compare(menu.clears, 1)
      compare(input.text, "abc")
    }
    function test_other_keys_unchanged() {
      keyClick("j"); keyClick("k"); keyClick(Qt.Key_Down)
      compare(input.text, "jk")
      compare(menu.calls, ["select 1"])
    }
    function test_space_previews_after_moving() {
      keyClick(Qt.Key_Space)
      compare(input.text, " ")
      press("j")
      keyClick(Qt.Key_Space)
      verify(menu.previewing)
      menu.calls = []
      menu.selectedFile = ""
      keyClick(Qt.Key_Down); keyClick("j"); keyClick("k"); press("j")
      compare(menu.calls, ["select 1", "select 1", "select -1", "select 1"])
      verify(menu.previewing)
      menu.selectedFile = "/b"
      keyClick(Qt.Key_Escape)
      verify(!menu.previewing)
      keyClick(Qt.Key_Space)
      keyClick(Qt.Key_Space)
      verify(!menu.previewing)
      compare(input.text, " ")
    }
    function test_space_types_without_a_file() {
      menu.selectedFile = ""
      keyClick(Qt.Key_Down)
      keyClick(Qt.Key_Space)
      compare(input.text, " ")
      verify(!menu.previewing)
    }
    function test_inactive_cursor_settles() { menu.cursorActive = false; press("l"); compare(menu.calls, ["settle"]) }
    function test_dialog_keeps_keys() { menu.swallow = menu.deleteConfirmOpen = menu.moving = true; press("jl"); keyClick(Qt.Key_Space); compare(menu.calls, []); verify(!menu.previewing) }
  }
}
