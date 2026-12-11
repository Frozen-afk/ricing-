//@ pragma UseQApplication
import QtQuick
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Toasts {} }
    Variants { model: Quickshell.screens; SessionMenu {} }

    // touch singletons so they start with the shell
    Component.onCompleted: { Sys.s; Notifs.dnd }
}
