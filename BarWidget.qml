import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "fabio.sudopopup"

  readonly property string stateDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/sudo-popup"
  property var pending: []
  property var history: []

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // sudo-popup writes one pending.<pid> file per open window and a short history.
  Process {
    id: pendingProc
    command: ["sh", "-c", "cat \"$1\"/pending.* 2>/dev/null", "sh", root.stateDir]
    stdout: StdioCollector {
      onStreamFinished: root.pending = text.split("\n").filter(l => l.length > 0)
    }
  }

  Process {
    id: historyProc
    command: ["sh", "-c", "tail -n 3 \"$1\"/history 2>/dev/null", "sh", root.stateDir]
    stdout: StdioCollector {
      onStreamFinished: root.history = text.split("\n").filter(l => l.length > 0).reverse()
    }
  }

  // Focus only the exact window address sudo-popup found by PID, never a title match.
  Process {
    id: focusProc
    command: ["sh", "-c",
      "a=$(head -n1 \"$(ls -t \"$1\"/addr.* 2>/dev/null | head -n1)\" 2>/dev/null); " +
      "case $a in 0x*[!0-9a-f]*|0x|'') exit 1 ;; 0x*) ;; *) exit 1 ;; esac; " +
      "hyprctl dispatch \"hl.dsp.focus({ window = \\\"address:$a\\\" })\" || hyprctl dispatch focuswindow \"address:$a\"",
      "sh", root.stateDir]
  }

  Timer {
    interval: 1500
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (!pendingProc.running) pendingProc.running = true
      if (!historyProc.running) historyProc.running = true
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.pending.length > 0 ? "󰌆" : "󰒃"
    active: root.pending.length > 0
    dimmed: root.pending.length === 0
    tooltipText: root.pending.length > 0
      ? "Root is waiting for your password:\n  " + root.pending.join("\n  ") + "\nClick to jump there."
      : (root.history.length > 0
          ? "No sudo requests waiting. Recent:\n" + root.history.join("\n")
          : "No sudo requests yet. Your machine is behaving.")

    onPressed: function(b) {
      if (root.pending.length > 0 && !focusProc.running) focusProc.running = true
    }
  }
}
