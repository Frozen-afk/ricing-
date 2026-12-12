//@ pragma UseQApplication
import QtQuick
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Toasts {} }
    Variants { model: Quickshell.screens; SessionMenu {} }
    Variants { model: Quickshell.screens; ShotUI {} }
    Variants { model: Quickshell.screens; OsdWindow {} }
    Variants { model: Quickshell.screens; Overview {} }

    // touch singletons so they start with the shell
    Component.onCompleted: { Sys.s; Notifs.dnd; Osd.armed }
}
