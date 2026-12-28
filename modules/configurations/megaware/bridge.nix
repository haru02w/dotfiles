# LAN bridge: host and Incus instances share 192.168.0.0/24.
{
  den.aspects.megaware.nixos.networking.networkmanager.ensureProfiles.profiles = {
    br0 = {
      connection = {
        id = "br0";
        type = "bridge";
        interface-name = "br0";
      };
      # enp5s0's MAC, so the router keeps megaware's DHCP lease.
      ethernet.cloned-mac-address = "ac:22:0b:2d:af:79";
      bridge.stp = false;
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
    br0-port = {
      connection = {
        id = "br0-port";
        type = "ethernet";
        interface-name = "enp5s0";
        controller = "br0";
        port-type = "bridge";
      };
    };
  };
}
