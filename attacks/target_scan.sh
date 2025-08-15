#!/usr/bin/env bash

source "./lib/color.sh"
source "./lib/banner.sh"
source "./modules/iface_dc.sh"
source "./modules/iface_list.sh"
source "./modules/iface_management.sh"


# === Globals ===
OUTPUT_PREFIX="./target/scan"
CSV_FILE="${OUTPUT_PREFIX}-01.csv"
PARSED_FILE="./target/scanned_targets.csv"
PARSED_APS="./target/aps_parsed.txt"

SCAN_IFACE=""
SCAN_BAND=""

show_banner

# === Setup directories ===
setup_directories() {
  mkdir -p ./target/selected ./target ./target/handshake
}


# === Frequency Selection ===
show_frequency_menu() {
  clear
  show_banner
  echo -e "${CYAN}[*] Select frequency band to scan:${NC}\n"
  echo -e "  ${YELLOW}[1]${NC} 2.4 GHz (channels 1-14)"
  echo -e "  ${YELLOW}[2]${NC} 5 GHz (channels 36-165)"
  echo -e "  ${YELLOW}[3]${NC} Both 2.4 & 5 GHz (all channels)"
  echo
  echo -e "  ${YELLOW}[99]${NC} Back to interface selection\n"
  echo -ne "${GREEN}[twin@kali]-[~]${NC} "
}

select_frequency() {
  while true; do
    show_frequency_menu
    read -r freq_choice

    case "$freq_choice" in
      1)
        SCAN_BAND="abg"  # 2.4 GHz band
        SCAN_CHANNELS=""
        echo -e "${GREEN}[+] Selected 2.4 GHz (channels 1–14)${NC}\n"
        break
        ;;
      2)
        SCAN_BAND="a"  # 5 GHz band
        SCAN_CHANNELS=""
        echo -e "${GREEN}[+] Selected 5 GHz (channels 36–165)${NC}\n"
        break
        ;;
      3)
        SCAN_BAND=""  # All bands
        SCAN_CHANNELS=""
        echo -e "${GREEN}[+] Selected all bands${NC}\n"
        break
        ;;
      99)
        echo -e "${YELLOW}[↩] Reverting interface changes and returning to interface selection...${NC}"
        set_interface_managed_mode "$SCAN_IFACE"
        restart_network_manager
        select_interface
        ;;
      *)
        echo -e "${RED}[!] Invalid option.${NC}"
        ;;
    esac
  done
}

# === Scanning ===
cleanup_old_scans() {
  echo -e "${CYAN}[*] Cleaning old scan files...${NC}"
  rm -f "${OUTPUT_PREFIX}"-*.csv "${OUTPUT_PREFIX}"-*.netxml "${OUTPUT_PREFIX}"-*.kismet.csv "$PARSED_APS" &>/dev/null
}

launch_airodump() {
  echo -e "${CYAN}[*] Launching airodump-ng on $SCAN_IFACE...${NC}"
  echo
  echo -e "${YELLOW}[i] Press Ctrl + C inside the xterm window to terminate scanning.${NC}\n"

  local geometry="150x40-0+0"

  if [ -n "$SCAN_BAND" ]; then
    xterm -geometry "$geometry" -T "AIRODUMP SCAN" -e "airodump-ng -w ${OUTPUT_PREFIX} --output-format csv --band $SCAN_BAND $SCAN_IFACE"
  else
    xterm -geometry "$geometry" -T "AIRODUMP SCAN" -e "airodump-ng -w ${OUTPUT_PREFIX} --output-format csv $SCAN_IFACE"
  fi

  sleep 1

  # Move handshake capture if exists
  local cap_file="${OUTPUT_PREFIX}-01.cap"
  if [ -f "$cap_file" ]; then
    mkdir -p ./target/handshake
    mv -f "$cap_file" "./target/handshake/"
    echo -e "${GREEN}[+] Handshake detected and saved to ./target/handshake/${cap_file##*/}${NC}"
  fi

  if [ -f "$CSV_FILE" ]; then
    cp "$CSV_FILE" "$PARSED_FILE"
  else
    echo -e "${RED}[!] CSV scan result not found.${NC}"
    exit 1
  fi
}

# === Parsing ===
parse_csv_to_aps() {
  if [ ! -f "$PARSED_FILE" ]; then
    echo -e "${RED}[!] No CSV file to parse.${NC}"
    exit 1
  fi

  awk '/^BSSID/{header=1; next} /^Station MAC/{exit} header && NF' "$PARSED_FILE" > "$PARSED_APS"
}

# === Display ===
display_access_points() {
  show_banner
  echo -e "${CYAN}[*] Detected Access Points:${NC}\n"

  if [ ! -s "$PARSED_APS" ]; then
    echo -e "${RED}[!] No APs found.${NC}\n"
  else
    IFS=$'\n' read -d '' -r -a ap_lines < "$PARSED_APS"

    printf "${YELLOW}%-4s %-20s %-20s %-8s %-10s %-15s %-8s %-8s${NC}\n" "ID" "ESSID" "BSSID" "CHAN" "ENC" "AUTH" "BEACONS" "SIG"
    echo "-----------------------------------------------------------------------------------------------"

    for i in "${!ap_lines[@]}"; do
      line="${ap_lines[$i]}"
      IFS=',' read -r BSSID FIRST_SEEN LAST_SEEN CHAN SPEED ENC CIPHER AUTH POWER BEACONS IV LANIP IDLEN ESSID KEY <<< "$line"

      CHAN=$(echo "$CHAN" | xargs)
      ENC=$(echo "$ENC" | xargs)
      AUTH=$(echo "$AUTH" | xargs)
      BEACONS=$(echo "$BEACONS" | xargs)
      POWER=$(echo "$POWER" | xargs)
      ESSID=$(echo "$ESSID" | xargs)

      printf "${YELLOW}[%2d]${NC} %-20s %-20s %-8s %-10s %-15s %-8s %-8s\n" \
        "$i" "$ESSID" "$BSSID" "$CHAN" "$ENC" "$AUTH" "$BEACONS" "$POWER"
    done
    echo
  fi

  echo -e "${YELLOW}[97]${NC} Rescan\n"
  echo -e "${YELLOW}[98]${NC} Back to frequency selection"
  echo -e "${YELLOW}[99]${NC} Back to interface selection\n"
}


select_ap() {
  while true; do
    echo -ne "${GREEN}[twin@kali]-[~]${NC} "
    read -r ap_index

    case "$ap_index" in
      97)
        echo -e "${YELLOW}[*] Rescanning for APs...${NC}"
        sleep 0.7
        cleanup_old_scans
        launch_airodump
        parse_csv_to_aps
        display_access_points
        ;;
      98)
        echo -e "${YELLOW}[*] Returning to frequency selection...${NC}"
        sleep 0.7
        select_frequency
        cleanup_old_scans
        launch_airodump
        parse_csv_to_aps
        display_access_points
        ;;
      99)
        echo -e "${YELLOW}[↩] Returning to interface selection... Reverting interface changes.${NC}"
        sleep 0.7
        set_interface_managed_mode "$SCAN_IFACE"
        restart_network_manager
        select_interface
        select_frequency
        cleanup_old_scans
        launch_airodump
        parse_csv_to_aps
        display_access_points
        ;;
      *)
        if ! [[ "$ap_index" =~ ^[0-9]+$ ]]; then
          echo -e "${RED}[!] Invalid input. Enter a valid number.${NC}"
          continue
        fi

         IFS=$'\n' read -d '' -r -a ap_lines < "$PARSED_APS"

        if (( ap_index >= 0 && ap_index < ${#ap_lines[@]} )); then
          selected_line="${ap_lines[$ap_index]}"
          IFS=',' read -r BSSID FIRST_SEEN LAST_SEEN CHAN SPEED ENC CIPHER AUTH POWER BEACONS IV LANIP IDLEN ESSID KEY <<< "$selected_line"

          clear
          show_banner
          echo -e "${GREEN}[✓] Selected Target:${NC}\n"
          printf "    %-14s : ${YELLOW}%.20s${NC}\n" "ESSID"       "$ESSID"
          printf "    %-14s : ${YELLOW}%.17s${NC}\n" "BSSID"       "$BSSID"
          printf "    %-14s : ${YELLOW}%-s${NC}\n"  "Channel"     "$CHAN"
          printf "    %-14s : ${YELLOW}%-s${NC}\n"  "Encryption"  "$ENC"
          printf "    %-14s : ${YELLOW}%-s${NC}\n"  "Auth"        "$AUTH"
          echo

          echo -ne "${CYAN}Is this the correct target? [y/N]: ${NC}"
          read -r confirm
          case "$confirm" in
            [yY][eE][sS]|[yY])
              echo -e "${GREEN}Confirmed. Proceeding...${NC}"

              mkdir -p target/selected
              echo "$BSSID" > target/selected/target_bssid
              echo "$ESSID" > target/selected/target_essid
              echo "$CHAN"  > target/selected/target_channel

              # Use existing restore function here
              restore_interface_and_network

              echo -e "${CYAN}[*] Ready for next steps.${NC}"
              # Call next function here
              break
              ;;
            *)
              echo -e "${YELLOW}[↩] Select another AP or choose rescan/back.${NC}"
              ;;
          esac
        else
          echo -e "${RED}[!] Invalid AP index.${NC}"
        fi
        ;;
    esac
  done
}

# === Main ===
main() {
  setup_directories
  select_interface
  select_frequency
  cleanup_old_scans
  launch_airodump
  parse_csv_to_aps
  display_access_points
  select_ap
}

main
