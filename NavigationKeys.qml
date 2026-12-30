import QtQuick

Item {
  id: keys

  property var menu: null
  property Item stockHandler: null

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
    parent = input.parent
    input.keyHandler = keys
  }

  function move(event) {
    if (event.modifiers !== Qt.ControlModifier) return false
    if (event.key === Qt.Key_J) menu.select(1)
    else if (event.key === Qt.Key_K) menu.select(-1)
    else if (event.key === Qt.Key_D) menu.select(6)
    else if (event.key === Qt.Key_U) menu.select(-6)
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
  Keys.forwardTo: stockHandler ? [stockHandler] : []
  Keys.onPressed: function(event) { event.accepted = move(event) }
}
