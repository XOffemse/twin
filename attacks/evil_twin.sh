#!/usr/bin/env bash

set -e
source "./lib/color.sh"
source "./lib/banner.sh"
source "./modules/iface_dc.sh"
source "./modules/iface_list.sh"
source "./modules/iface_management.sh"

show_banner

choose_target_source() {
  while true; do
    clear
    show_banner
    echo -e "${CYAN}Select Target Source:${NC}\n"
    echo -e "  ${YELLOW}[1]${NC} Use previously saved target from ./target/selected/"
    echo -e "  ${YELLOW}[2]${NC} Perform full target scan "
    echo
    echo -e "  ${YELLOW}[99]${NC} Exit\n"
    echo -ne "${GREEN}[twin@kali]-[~]${NC} "

    read -r choice
    case "$choice" in
      1)
        if [[ -f target/selected/target_essid && -f target/selected/target_channel && -f target/selected/target_bssid ]]; then
          echo -e "${GREEN}[+] Using saved target.${NC}"
          break
        else
          echo -e "${RED}[!] No saved target found. Please run a scan first.${NC}"
          read -rp "Press Enter to continue..."
        fi
        ;;
      2)
        echo -e "${YELLOW}[i] Running full target scan (target_scan.sh)...${NC}"
        if [[ -x ./attacks/target_scan.sh ]]; then
          ./attacks/target_scan.sh
        else
          echo -e "${RED}[!] target_scan.sh not found or not executable.${NC}"
          read -rp "Press Enter to continue..."
          continue
        fi
        ;;
      99)
        echo -e "${YELLOW}Exiting...${NC}"
        exit 0
        ;;
      *)
        echo -e "${RED}[!] Invalid option.${NC}"
        ;;
    esac
  done
}

# === Load and confirm target ===
choose_target_source

ESSID=$(<target/selected/target_essid)
CHANNEL=$(<target/selected/target_channel)
BSSID=$(<target/selected/target_bssid)
VENDOR=$(echo "$BSSID" | cut -d':' -f1-3)

clear
show_banner

echo -e "${CYAN}Selected Target:${NC}"
echo -e "  ESSID:   ${GREEN}$ESSID${NC}"
echo -e "  Channel: ${GREEN}$CHANNEL${NC}"
echo -e "  BSSID:   ${GREEN}$BSSID${NC} [Vendor: $VENDOR]"
echo

read -rp "$(echo -e ${CYAN}Proceed with this target? [y/N]:${NC} )" confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo -e "${RED}Aborted by user.${NC}"
  exit 1
fi

select_deauth_method() {
  while true; do
    clear
    show_banner
    echo -e "${CYAN}[*] Select deauthentication method:${NC}\n"
    echo -e "  ${YELLOW}[1]${NC} aireplay-ng"
    echo -e "  ${YELLOW}[2]${NC} mdk3"
    echo -e "  ${YELLOW}[3]${NC} mdk4"
    echo
    echo -ne "${GREEN}[twin@kali]-[~]${NC} "

    read -r method_choice
    case "$method_choice" in
      1)
        DEAUTH_METHOD="aireplay-ng"
        echo -e "${GREEN}[+] Selected method: aireplay-ng${NC}"
        break
        ;;
      2)
        DEAUTH_METHOD="mdk3"
        echo -e "${GREEN}[+] Selected method: mdk3${NC}"
        break
        ;;
      3)
        DEAUTH_METHOD="mdk4"
        echo -e "${GREEN}[+] Selected method: mdk4${NC}"
        break
        ;;
      *)
        echo -e "${RED}[!] Invalid option. Choose 1, 2, or 3.${NC}"
        ;;
    esac
  done
}

# === Proceed to interface selection and method selection ===
select_interface
select_deauth_method

# [Continue with attack logic below...]
