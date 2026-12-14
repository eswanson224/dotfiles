{ lib, pkgs, ... }:

let
  ip = lib.getExe' pkgs.iproute2 "ip";
  # Tailscale's routing table and a policy-rule priority ahead of wg-quick's.
  tailscaleTable = "52";
  tailscalePriority = "5200";
in
{
  # AirVPN full-tunnel WireGuard connection, driven by AirVPN's generated
  # wg-quick config. The path is a string, not a Nix path literal, so the file
  # is read at runtime and its private and preshared keys stay out of the
  # world-readable Nix store. Install it with:
  #   sudo install -D -m 0600 -o root -g root <file>.conf /etc/wireguard/airvpn.conf
  networking.wg-quick.interfaces.airvpn = {
    configFile = "/etc/wireguard/airvpn.conf";
    # Bring the tunnel up on demand: systemctl start wg-quick-airvpn
    autostart = false;
  };

  # Keep the tailnet reachable while the full tunnel is up. wg-quick inserts its
  # catch-all rule just ahead of Tailscale's rules (priority 5210+), so traffic
  # for tailnet addresses, including the MagicDNS resolver 100.100.100.100 that
  # Tailscale writes into resolv.conf, would be sent into AirVPN and lost,
  # breaking all DNS. Consult Tailscale's table first; suppress_prefixlength 0
  # ignores a default route there (exit node), so AirVPN stays the default.
  systemd.services.wg-quick-airvpn = {
    postStart = ''
      ${ip} -4 rule del priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0 2>/dev/null || true
      ${ip} -4 rule add priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0
      ${ip} -6 rule del priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0 2>/dev/null || true
      ${ip} -6 rule add priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0
    '';
    postStop = ''
      ${ip} -4 rule del priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0 || true
      ${ip} -6 rule del priority ${tailscalePriority} table ${tailscaleTable} suppress_prefixlength 0 || true
    '';
  };
}
