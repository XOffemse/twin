# modules/interface.sh

# --- Interface filtering ---
interface_is_real() {
  test -d "/sys/class/net/$1/device"
}

interface_is_wireless() {
  if grep -qs "DEVTYPE=wlan" "/sys/class/net/$1/uevent" 2>/dev/null; then
    return 0
  elif [ -d "/sys/class/net/$1/wireless" ]; then
    return 0
  else
    return 1
  fi
}

interface_hardware() {
  local iface="$1"
  local hw_device="/sys/class/net/$iface/device"
  local hw_info="$hw_device/modalias"

  if [ ! -f "$hw_info" ]; then
    InterfaceHardwareBus=""
    InterfaceHardwareID=""
    return 1
  fi

  InterfaceHardwareBus="$(cut -d ":" -f 1 "$hw_info")"

  case "$InterfaceHardwareBus" in
    usb)
      InterfaceHardwareID="$(cut -d ":" -f 2 "$hw_info" | cut -b 1-10 | sed 's/^.//;s/p/:/')"
      ;;
    pci|pcmcia|sdio)
      InterfaceHardwareID="$(cat "$hw_device/vendor" 2>/dev/null):$(cat "$hw_device/device" 2>/dev/null)"
      ;;
    *)
      InterfaceHardwareID="$(cat "$hw_device/idVendor" 2>/dev/null):$(cat "$hw_device/idProduct" 2>/dev/null)"
      InterfaceHardwareBus="usb"
      ;;
  esac

  if echo "$InterfaceHardwareID" | grep -Eq "^:|:$"; then
    InterfaceHardwareBus=""
    InterfaceHardwareID=""
    return 1
  fi

  InterfaceHardwareID=${InterfaceHardwareID//0x/}
  return 0
}

interface_chipset() {
  local iface="$1"
  if ! interface_hardware "$iface"; then
    InterfaceChipset="Unknown chipset"
    return 1
  fi

  case "$InterfaceHardwareBus" in
    usb)
      InterfaceChipset=$(lsusb -d "$InterfaceHardwareID" 2>/dev/null | head -n1 | cut -f3- -d ":" | sed 's/^....//;s/ Network Connection//g;s/ Wireless Adapter//g;s/^ //')
      ;;
    pci|pcmcia)
      InterfaceChipset=$(lspci -d "$InterfaceHardwareID" 2>/dev/null | cut -f3- -d ":" | sed 's/Wireless LAN Controller //g;s/ Network Connection//g;s/ Wireless Adapter//g;s/^ //')
      ;;
    sdio)
      if [[ "${InterfaceHardwareID,,}" == 02d0* ]]; then
        InterfaceChipset="Broadcom $((0x${InterfaceHardwareID:5}))"
      else
        InterfaceChipset="Unknown chipset for SDIO device"
      fi
      ;;
    *)
      InterfaceChipset="Unknown chipset & device bus"
      ;;
  esac

  if [ -z "$InterfaceChipset" ]; then
    InterfaceChipset="Unknown chipset"
  fi
  return 0
}
