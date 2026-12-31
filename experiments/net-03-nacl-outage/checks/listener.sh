#!/bin/bash
# Stand-in for the app: answers HTTP on 8080, so the inbound test has something to reach.
cat > /etc/systemd/system/app-listener.service <<'UNIT'
[Unit]
Description=App listener on 8080
After=network-online.target

[Service]
ExecStart=/usr/bin/python3 -m http.server 8080 --directory /tmp
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now app-listener
