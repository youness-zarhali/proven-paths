#!/bin/bash
# Egress probe: one HTTPS call per second, one line per call (UTC time, OK/FAIL, HTTP code, seconds).
cat > /usr/local/bin/egress-probe <<'PROBE'
#!/bin/bash
while true; do
  t=$(date -u +%FT%T.%3NZ)
  r=$(curl -s -o /dev/null -m 2 -w '%{http_code} %{time_total}' https://checkip.amazonaws.com)
  [ "${r%% *}" = "200" ] && s=OK || s=FAIL
  echo "$t $s $r"
  sleep 1
done
PROBE
chmod +x /usr/local/bin/egress-probe

cat > /etc/systemd/system/egress-probe.service <<'UNIT'
[Unit]
Description=Egress probe
After=network-online.target

[Service]
ExecStart=/usr/local/bin/egress-probe
StandardOutput=append:/var/log/egress-probe.log
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now egress-probe
