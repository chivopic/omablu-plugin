import QtQuick
import qs.Commons
import qs.Commons as Commons

// Plain-text display primitive: enforces Text.PlainText on every label in the
// plugin so untrusted Bluetooth device names can never inject rich-text markup.
Text {
  textFormat: Text.PlainText
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body
}
