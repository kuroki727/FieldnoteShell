import QtQuick
import "../services" as Services
import "../themes"

FontLoader {
    source: Services.State.interfaceFontFile.startsWith("/") ? Services.State.fileUrl(Services.State.interfaceFontFile) : ""
    onStatusChanged: Theme.registeredInterfaceFont = status === FontLoader.Ready ? name : ""
}
