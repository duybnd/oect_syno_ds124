#!/usr/bin/env sh
#
# Copyright (C) 2022 Ing <https://github.com/wjz304>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

if [ "${1}" = "late" ]; then
  echo "Installing addon dtimesync - ${1}"

  if [ -f "/tmpRoot/usr/lib/systemd/system/dtimesync.service" ]; then
    echo "Service exist"
  else
    mkdir -p "/tmpRoot/usr/lib/systemd/system"
    DEST="/tmpRoot/usr/lib/systemd/system/dtimesync.service"
    {
        echo "[Unit]"
        echo "Description=DD Time Synchronizing"
        echo "After=multi-user.target"
        echo
        echo "[Service]"
        echo "Type=oneshot"
        echo "RemainAfterExit=yes"
        echo "ExecStart=-/usr/sbin/ntpdate time.google.com"
        echo
        echo "[Install]"
        echo "WantedBy=multi-user.target"
    } >"${DEST}"

    mkdir -vp /tmpRoot/usr/lib/systemd/system/multi-user.target.wants
    ln -vsf /usr/lib/systemd/system/dtimesync.service /tmpRoot/usr/lib/systemd/system/multi-user.target.wants/dtimesync.service
  fi

  
elif [ "${1}" = "uninstall" ]; then
  echo "Installing addon dtimesync - ${1}"

  rm -f "/tmpRoot/usr/lib/systemd/system/multi-user.target.wants/dtimesync.service"
  rm -f "/tmpRoot/usr/lib/systemd/system/dtimesync.service"

fi
