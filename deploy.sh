#!/usr/bin/env bash
set -euo pipefail

export CH5CLI_DEPLOY_USER="FILL_IN_TSW1060_USER_HERE"
export CH5CLI_DEPLOY_PW="FILL_IN_TSW1060_PASSWORD_HERE"

echo $CH5CLI_DEPLOY_USER:$CH5CLI_DEPLOY_PW

wget -O ./TSW-1060/index.html http://<HOME_ASSISTANT_IP_ADDRESS>:8123/local/dashboard-crestron.html
sed -i ''  's/PASTE_YOUR_TOKEN_HERE/<HOME_ASSISTANT_LONG_LIVED_TOKEN>/g' ./TSW-1060/index.html

PANELS=(
  <HOSTNAME_OF_DASHBOARD_1>
  <HOSTNAME_OF_DASHBOARD_2>
  # <HOSTNAME_OF_DASHBOARD_3>
)

page_for() {
  #Replaces the default dashboard in the webpage based on the hostname of the device.  
  # The TSW-1060's get hostname routines I couldn't get working, but this works just as well
  local h
  h=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  case "$h" in
    *1stfloor) echo p1 ;;
    *2ndfloor) echo p2 ;; 
    *bedroom1) echo p3 ;;
    *bedroom2) echo p4 ;;
    *cameras)  echo p5 ;;
    *) echo "No page match for hostname: $1" >&2; return 1 ;;
  esac
}

for host in "${PANELS[@]}"; do
  page=$(page_for "$host")
  build=$(mktemp -d)
  cp -r ./TSW-1060/. "$build"
  echo "window.HOME_PAGE = \"$page\";" > "$build/panel-config.js"

  mkdir -p "./out/$host"
  ch5-cli archive -p ha-panel -d "$build" -o "./out/$host"
  
  #Generate a SSH Key called crestron_ch5 (or change the line below to whatever you want) and import it on the panel.
  #You could omit the -u and -i designations and it will prompt you for credentials
  ch5-cli deploy -H "$host" -t touchscreen -u admin -i ~/.ssh/crestron_ch5 "./out/$host/ha-panel.ch5z"

  rm -rf "$build"
  echo "Deployed $page to $host"
done
