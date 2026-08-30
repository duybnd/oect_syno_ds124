#!/usr/bin/env sh
#
# Copyright (C) 2022 Ing <https://github.com/wjz304>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

if [ "${1}" = "jrExit" ]; then
  echo "Installing addon diseee - ${1}"

  /usr/bin/ethtool --set-eee eth0 eee off

elif [ "${1}" = "late" ]; then
  echo "Installing addon diseee - ${1}"
  
  if [ -f "/tmpRoot/usr/lib/systemd/system/diseee.service" ]; then
    echo "Service exist"
  else
    mkdir -p "/tmpRoot/usr/lib/systemd/system"
    DEST="/tmpRoot/usr/lib/systemd/system/diseee.service"
    {
        echo "[Unit]"
        echo "Description=Disable EEE"
        echo "After=multi-user.target"
        echo
        echo "[Service]"
        echo "Type=oneshot"
        echo "RemainAfterExit=yes"
        echo "ExecStart=-/usr/bin/ethtool --set-eee eth0 eee off"
        echo
        echo "[Install]"
        echo "WantedBy=multi-user.target"
    } >"${DEST}"

    mkdir -vp /tmpRoot/usr/lib/systemd/system/multi-user.target.wants
    ln -vsf /usr/lib/systemd/system/diseee.service /tmpRoot/usr/lib/systemd/system/multi-user.target.wants/diseee.service
  fi
  
elif [ "${1}" = "uninstall" ]; then
  echo "Installing addon diseee - ${1}"

  rm -f "/tmpRoot/usr/lib/systemd/system/multi-user.target.wants/diseee.service"
  rm -f "/tmpRoot/usr/lib/systemd/system/diseee.service"

fi
