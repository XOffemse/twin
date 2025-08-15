#!/usr/bin/env bash
source "./modules/iface_dc.sh"
# Interface Listing and Selection Logic

get_all_real_wireless_interfaces() {
  mapfile -t all_ifaces < <(ip -o link show | awk -F': ' '{print $2}' | grep -Ev 'lo|tun|docker' | sort)
  InterfaceListWireless=()
  for iface in "${all_ifaces[@]}"; do
    if interface_is_real "$iface" && interface_is_wireless "$iface"; then
      InterfaceListWireless+=("$iface")
    fi
  done
}

show_interface_selection_menu() {
  show_banner
  echo -e "${CYAN}[*] Select a wireless interface for target scanning.${NC}\n"

  if [ "${#InterfaceListWireless[@]}" -eq 0 ]; then
    echo -e "${RED}[!] No wireless interfaces found.${NC}"
    exit 1
  fi

  for i in "${!InterfaceListWireless[@]}"; do
    iface="${InterfaceListWireless[$i]}"
    interface_chipset "$iface"
    chipset_desc=${InterfaceChipset:-"Unknown chipset"}
    printf "  ${YELLOW}[%d]${NC} %-8s  [+] %s\n" "$((i+1))" "$iface" "$chipset_desc"
  done

  echo
  echo -e "  ${YELLOW}[99]${NC} Back to main menu\n"
  echo -ne "${GREEN}[twin@kali]-[~]${NC} "
}

select_interface() {
  while true; do
    get_all_real_wireless_interfaces
    show_interface_selection_menu
    read -r index

    local iface_count="${#InterfaceListWireless[@]}"

    if [[ "$index" =~ ^[0-9]+$ ]]; then
      if (( index >= 1 && index <= iface_count )); then
        SCAN_IFACE="${InterfaceListWireless[$((index-1))]}"
        echo -e "${GREEN}[+] Selected interface: $SCAN_IFACE${NC}\n"
        kill_interfering_processes
        set_interface_monitor_mode "$SCAN_IFACE"
        break
      elif (( index == 99 )); then
        echo -e "${YELLOW}[↩] Returning to main menu...${NC}"
        exit 0
      else
        echo -e "${RED}[!] Invalid selection.${NC}"
      fi
    else
      echo -e "${RED}[!] Invalid input.${NC}"
    fi
  done
}
