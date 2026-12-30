import QtQuick

Item {
  id: keys

  property var menu: null
  property Item stockHandler: null
  property Item field: null

  function findInput(node) {
    if (!node) return null
    if (node.keyHandler) return node
    var inside = node.contentItem ? [node.contentItem] : node.data || []
    for (var i = 0; i < inside.length; i++) {
      var input = findInput(inside[i])
      if (input) return input
    }
    return null
  }

  function attach() {
    var input = findInput(menu)
    if (!input) return console.warn("launcher: search field not found, Ctrl movement keys are off")
    stockHandler = input.keyHandler
    field = input
    parent = input.parent
    input.keyHandler = keys
  }

  function peek(event) {
    if (menu.deleteConfirmOpen) return false
    var plain = event.modifiers === Qt.NoModifier
    if (menu.previewing && (event.key === Qt.Key_Escape || (plain && event.key === Qt.Key_Space))) menu.previewing = false
    else if (menu.previewing && plain && event.key === Qt.Key_J) step(1)
    else if (menu.previewing && plain && event.key === Qt.Key_K) step(-1)
    else if (plain && event.key === Qt.Key_Space && menu.moving && menu.selectedFile) menu.previewing = true
    else {
      if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_PageUp, Qt.Key_PageDown].indexOf(event.key) >= 0) menu.moving = true
      return false
    }
    return true
  }

  function step(rows) {
    menu.moving = true
    menu.select(rows)
  }

  function move(event) {
    if (event.modifiers !== Qt.ControlModifier) return false
    if (event.key === Qt.Key_J) step(1)
    else if (event.key === Qt.Key_K) step(-1)
    else if (event.key === Qt.Key_D) step(6)
    else if (event.key === Qt.Key_U) step(-6)
    else if (event.key === Qt.Key_H) { if (!event.isAutoRepeat) menu.goBack() }
    else if (event.key === Qt.Key_L) { if (!event.isAutoRepeat) enter() }
    else return false
    return true
  }

  function enter() {
    if (menu.cursorActive || menu.dmenuActive) menu.activateIndex(menu.selectedIndex)
    else menu.settleCursor()
  }

  Component.onCompleted: attach()
  Keys.forwardTo: stockHandler ? [firstKeys, stockHandler] : []
  Keys.onPressed: function(event) { event.accepted = move(event) }

  Item { id: firstKeys; Keys.onPressed: function(event) { event.accepted = keys.peek(event) } }
}
