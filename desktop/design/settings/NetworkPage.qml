import QtQuick
import qs.DankCommon.Common
import qs.DankCommon.Ds
import qs.Services
import qs.Modules.ControlCenter.Details

Column {
    spacing: Tokens.rim
    Box { WifiList { width: parent.width; bare: true } }
    Box {
        name: "VPN"
        visible: DMSNetworkService.profiles.length > 0
        Repeater {
            model: DMSNetworkService.profiles
            SettingRow {
                required property var modelData
                live: true
                icon: "vpn_key"
                text: modelData.name
                onClicked: DMSNetworkService.toggleVpn(modelData.uuid)
                Switch { anchors.verticalCenter: parent.verticalCenter; live: false; on: DMSNetworkService.isActiveVpnUuid(modelData.uuid) }
            }
        }
    }
}
