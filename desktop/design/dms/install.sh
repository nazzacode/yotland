#!/usr/bin/env bash
# install.sh <DMS source>: the design's own files into the shell: Tokens next to Style, the controls as qs.DankCommon.Ds (pkgs/dms-shell.nix, before dms-design.patch)
DS=$(dirname "$(dirname "$(readlink -f "$0")")"); C=$1/dank-qml-common/DankCommon
set -e; mkdir -p $C/Ds; cp $DS/qml/*.qml $DS/qml/*.js $C/Ds/; cp -f $DS/dms/Ink.qml $C/Ds/Ink.qml; chmod -R u+w $C/Ds; mv $C/Ds/Tokens.qml $C/Common/; rm $C/Ds/Icon.qml
sed -i "s/^import QtQuick$/import QtQuick\nimport qs.DankCommon.Common/" $C/Ds/{Switch,Slider,Label,Button,Tabs,Line,Glass,Menu,Peek}.qml
