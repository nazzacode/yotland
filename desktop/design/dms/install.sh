#!/usr/bin/env bash
# install.sh <DMS source>: the design's own files into the shell: Tokens next to Style, the controls as qs.DankCommon.Ds (pkgs/dms-shell.nix, before dms-design.patch)
DS=$(dirname "$(dirname "$(readlink -f "$0")")"); C=$1/dank-qml-common/DankCommon
set -e; mkdir -p $C/Ds; cp $DS/qml/*.qml $DS/qml/*.js $C/Ds/; cp -f $DS/dms/{Ink,Icon,Label}.qml $C/Ds/; chmod -R u+w $C/Ds; mv $C/Ds/Tokens.qml $C/Common/
sed -i "s/^import QtQuick$/import QtQuick\nimport qs.DankCommon.Common/" $C/Ds/{Switch,Slider,Button,Tabs,Line,Glass,Menu,MenuRow,MenuList,Peek,Wave,Level}.qml
# the settings window: ours in the place of the shell's own (design/settings)
W=${1:?}/quickshell/Modals/Settings; rm "$W/SettingsContent.qml" "$W/SettingsSidebar.qml" "$W/ProfileSection.qml"; cp -f $DS/settings/*.qml $DS/settings/rows.js "$W/"; chmod -R u+w "$W"
