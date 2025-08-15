#!/usr/bin/env bash

source "./lib/color.sh"
source "./lib/banner.sh"

clear

TARGET_STATE="default"

# Make all .sh files executable
chmod +x ./*.sh

# Root check
if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}Error: This script must be run as root.${NC}" >&2
  exit 1
fi

INSTALL_MARKER="/var/lib/twin/.initialized"
required_tools=(airmon-ng aireplay-ng airodump-ng xterm hostapd dnsmasq iw ip iptables)

spinner() {
  local pid=$!
  local delay=0.1
  local spinstr='|/-\'
  while kill -0 "$pid" 2>/dev/null; do
    for ((i=0; i<${#spinstr}; i++)); do
      printf "\r[%c] Installing..." "${spinstr:i:1}"
      sleep $delay
    done
  done
  printf "\r                         \r"
}

check_and_install_dependencies() {
  echo -e "${CYAN}[*] Checking required tools...${NC}"
  sleep 0.4

  for tool in "${required_tools[@]}"; do
    printf "→ %-12s : " "$tool"
    sleep 0.2
    if ! command -v "$tool" &>/dev/null; then
      echo -e "${RED}MISSING${NC}"
      printf "  Installing %-10s " "$tool"
      apt-get install -y "$tool" >/dev/null 2>&1 &
      spinner
      if command -v "$tool" &>/dev/null; then
        echo -e "${GREEN}[INSTALLED ✓]${NC}"
      else
        echo -e "${RED}[FAILED ✗]${NC}"
      fi
    else
      echo -e "${GREEN}FOUND ✓${NC}"
    fi
    sleep 0.1
  done

  mkdir -p "$(dirname "$INSTALL_MARKER")"
  touch "$INSTALL_MARKER"

  echo
  echo -e "${GREEN}[✓] All tools checked. Initialization complete.${NC}"
  echo -e "Press Enter to continue to the attack menu..."
  read -r
}


show_target_status() {
  local essid="N/A"
  local channel="N/A"
  local bssid="N/A"
  local vendor="N/A"

  if [[ "$TARGET_STATE" == "selected" ]]; then
    [[ -f target/selected/target_essid ]] && essid=$(< target/selected/target_essid)
    [[ -f target/selected/target_channel ]] && channel=$(< target/selected/target_channel)
    if [[ -f target/selected/target_bssid ]]; then
      bssid=$(< target/selected/target_bssid)
      vendor=$(echo "$bssid" | cut -d':' -f1-3)
    fi
  elif [[ -f default_target.txt ]]; then
    mapfile -t lines < default_target.txt
    essid="${lines[0]:-N/A}"
    channel="${lines[1]:-N/A}"
    bssid="${lines[2]:-N/A}"
    vendor=$(echo "$bssid" | cut -d':' -f1-3)
  fi

  printf "\n  ESSID:   ${CYAN}%s${NC}\n" "$essid"
  printf "  Channel: ${CYAN}%s${NC}\n" "$channel"
  printf "  BSSID:   ${CYAN}%s${NC} [%s]\n\n" "$bssid" "$vendor"
}

show_menu() {
  echo -e "${YELLOW}[*] Select an option${NC}\n"
  show_target_status
  echo -e "${GREEN}[1]${NC} Scan for Targets"
  echo -e "${GREEN}[2]${NC} Start Evil Twin Attack"
  echo -e "${GREEN}[3]${NC} About"
  echo -e "${GREEN}[4]${NC} Exit"
  echo
  read -rp "$(echo -e "${GREEN}[twin@kali]-[~]${NC} ")" choice
}

about() {
  clear
  show_banner
  echo -e "${CYAN}Twin - Fully automated Evil Twin attack tool${NC}"
  echo -e "${CYAN}Created to orchestrate Kali Linux tools in Bash.${NC}\n"
  echo -e "${YELLOW}Developed by Arman${NC}\n"
  read -rp "Press Enter to return to menu..."
}

start_scan() {
  ./attacks/target_scan.sh

  if [[ -f target/selected/target_bssid ]]; then
    TARGET_STATE="selected"
  else
    TARGET_STATE="default"
  fi

  read -rp "Press Enter to return to menu..."
}

start_attack() {
  ./attacks/evil_twin.sh
  read -rp "Press Enter to return to menu..."
}

main_menu() {
  while true; do
    show_banner
    show_menu

    case "$choice" in
      1) start_scan ;;
      2) start_attack ;;
      3) about ;;
      4) echo -e "${GREEN}Exiting...${NC}"; exit 0 ;;
      *) echo -e "${RED}Invalid option, please try again.${NC}"; sleep 1 ;;
    esac
  done
}

# Entry point
check_and_install_dependencies
TARGET_STATE="default"
main_menu
