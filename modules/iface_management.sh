#!/usr/bin/env bash
source "./modules/iface_dc.sh"
# Interface management tasks

kill_interfering_processes() {
  echo -e "${CYAN}[*] Killing interfering processes...${NC}"
  sudo airmon-ng check kill &>/dev/null
  echo -e "${GREEN}[+] Interfering processes stopped.${NC}"
}

set_interface_monitor_mode() {
  local iface="$1"
  echo -e "${CYAN}[*] Bringing interface $iface down...${NC}"
  ip link set "$iface" down
  sleep 1

  echo -e "${CYAN}[*] Setting interface $iface to monitor mode...${NC}"
  iw dev "$iface" set type monitor
  sleep 1

  echo -e "${CYAN}[*] Bringing interface $iface up...${NC}"
  ip link set "$iface" up
  sleep 2

  local current_mode
  current_mode=$(iw dev "$iface" info | grep -i 'type' | awk '{print $2}')
  if [ "$current_mode" = "monitor" ]; then
    echo -e "${GREEN}[+] $iface is now in monitor mode.${NC}\n"
  else
    echo -e "${RED}[!] Failed to set $iface to monitor mode.${NC}\n"
    exit 1
  fi
}

set_interface_managed_mode() {
  local iface="$1"
  echo -e "${CYAN}[*] Reverting $iface to managed mode...${NC}"
  ip link set "$iface" down
  iw dev "$iface" set type managed
  ip link set "$iface" up
  sleep 2
  echo -e "${GREEN}[+] $iface is now in managed mode.${NC}"
}

restart_network_manager() {
  echo -e "${CYAN}[*] Restarting NetworkManager...${NC}"
  systemctl restart NetworkManager
  sleep 2
  echo -e "${GREEN}[+] NetworkManager restarted.${NC}"
}

restore_interface_and_network() {
  echo -e "${CYAN}[*] Restoring interface ${YELLOW}$SCAN_IFACE${CYAN} to managed mode...${NC}"
  ip link set "$SCAN_IFACE" down
  sleep 0.5
  iw dev "$SCAN_IFACE" set type managed
  sleep 0.5
  ip link set "$SCAN_IFACE" up
  sleep 0.5
  echo -e "${GREEN}[+] Interface ${SCAN_IFACE} restored to managed mode.${NC}"

  echo -e "${CYAN}[*] Restarting NetworkManager...${NC}"
  systemctl restart NetworkManager.service
  sleep 1
}
