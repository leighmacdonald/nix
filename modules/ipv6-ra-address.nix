{ config, lib, pkgs, ... }:
let
  cfg = config.ipv6ra;

  sync = pkgs.writeShellScript "ipv6-ra-address-sync" ''
    set -eu
    iface=${lib.escapeShellArg cfg.interface}
    suffix=${lib.escapeShellArg cfg.hostSuffix}
    state=/run/ipv6-ra-address-$iface

    # The ISP router never sets the autonomous flag, so the kernel will not
    # SLAAC an address: the only source of a routable prefix is the on-link
    # /64 in its Router Advertisements. Read that prefix every run instead of
    # hardcoding it in the configuration.
    prefix=$(
      ${pkgs.iproute2}/bin/ip -6 route show dev "$iface" 2>/dev/null \
        | ${pkgs.gawk}/bin/awk '
            # on-link global /64 only: no via (not the /56 route or default),
            # never the fe80::/64 link-local prefix
            $1 ~ /^[0-9a-f:]+\/64$/ && $1 !~ /^fe80:/ && $0 !~ / via / {
              sub(/\/64$/, "", $1)
              if ($0 ~ / proto ra /) { ra = $1 }
              if (!first) { first = $1 }
            }
            END { print (ra != "" ? ra : first) }
          '
    )

    if [ -z "$prefix" ]; then
      echo "ipv6-ra: no on-link /64 advertised on $iface yet"
      exit 0
    fi

    case "$prefix" in
      *::) ;;
      *) prefix="$prefix:" ;;
    esac
    want="''${prefix}''${suffix}"

    old=
    if [ -r "$state" ]; then old=$(cat "$state"); fi

    if ! ${pkgs.iproute2}/bin/ip -6 addr show dev "$iface" \
        | grep -qE "^[[:space:]]*inet6 $want/64 "; then
      ${pkgs.iproute2}/bin/ip -6 addr replace "$want/64" dev "$iface"
      echo "ipv6-ra: $iface -> $want/64"
    fi

    # An address in a prefix the ISP no longer routes does not fail fast: the
    # outbound packets are silently dropped and every AAAA-first client hangs.
    # Retire the previous address so it can never be picked as a source again.
    if [ -n "$old" ] && [ "$old" != "$want" ]; then
      ${pkgs.iproute2}/bin/ip -6 addr del "$old/64" dev "$iface" 2>/dev/null || true
      echo "ipv6-ra: $iface retired stale $old/64"
    fi

    echo "$want" > "$state"
  '';
in
{
  options.ipv6ra = {
    enable = lib.mkEnableOption "an IPv6 address inside the router-advertised prefix";

    interface = lib.mkOption {
      type = lib.types.str;
      description = "Interface that receives the ISP router's Router Advertisements.";
    };

    hostSuffix = lib.mkOption {
      type = lib.types.str;
      description = ''
        Interface identifier appended to the advertised prefix, e.g. "200"
        yields <prefix>::200.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.ipv6-ra-address = {
      description = "Assign an address in the currently advertised IPv6 prefix";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" "dhcpcd.service" ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = sync;
      };
    };

    # The ISP renumbers without notice; poll so the host follows it instead of
    # sitting on a dead prefix until the next reboot.
    systemd.timers.ipv6-ra-address = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "15s";
        OnUnitActiveSec = "60s";
        Unit = "ipv6-ra-address.service";
      };
    };
  };
}
