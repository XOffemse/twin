#!/bin/bash
# banner.sh - display the T.W.I.N banner

source ./lib/color.sh

show_banner() {
  clear
  echo -e "${MAGENTA}╔══════════════════════════════════════╗${NC}"
  echo -e "${MAGENTA}║         T.W.I.N  -  Evil Twin Tool   ║${NC}"
  echo -e "${MAGENTA}╚══════════════════════════════════════╝${NC}"
  echo -e "${CYAN}    < Automation for Evil Twin Attacks >${NC}\n"
}
