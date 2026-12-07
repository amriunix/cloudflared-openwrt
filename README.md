# **OpenWrt cloudflared scripts — v1.0**

These versions include all the adjustments identified during our tests.

```
cloudflared-openwrt/
├── cloudflared.init    # Native OpenWrt service.
├── install.sh          # Supports installation.
├── enable.sh           # Enables automatic startup.
├── disable.sh          # Stops cloudflared and disables startup on boot.
└── upgrade.sh          # Supports online and offline upgrades, with automatic rollback.
└── README.md
```

# **Deployment**

## **Step 1 — Create a persistent scripts directory**

I suggest storing your management scripts under `/root` rather than `/tmp`, so they survive a reboot.

```
mkdir -p /root/cloudflared-openwrt
cd /root/cloudflared-openwrt
```

Save the five files above into this directory.

## **Step 2 — Set permissions**

```
chmod 700 /root/cloudflared-openwrt
chmod 700 /root/cloudflared-openwrt/*.sh
chmod 755 /root/cloudflared-openwrt/cloudflared.init
```

## **Step 3 — Install using the existing binary**

You have already downloaded and tested cloudflared, so no additional download is required.

```
cd /root/cloudflared-openwrt

./install.sh /tmp/cloudflared
```

Enter your Cloudflare Tunnel token when prompted.

## **Step 4 — Enable the service**

```
./enable.sh
```

## **Step 5 — Verify the tunnel**

```
/etc/init.d/cloudflared running

pidof cloudflared

logread -e cloudflared
```

For continuous monitoring:

```
logread -f -e cloudflared
```

Look for log messages similar to:

```
INF Starting tunnel
INF Initial protocol quic
INF Registered tunnel connection
INF Registered tunnel connection
```

The `Registered tunnel connection` messages indicate that cloudflared has established connections to Cloudflare.

# **Management commands**

| Operation       | Command                           |
| --------------- | --------------------------------- |
| Install online  | `./install.sh`                    |
| Install offline | `./install.sh /tmp/cloudflared`   |
| Enable          | `./enable.sh`                     |
| Disable         | `./disable.sh`                    |
| Upgrade online  | `./upgrade.sh`                    |
| Upgrade offline | `./upgrade.sh /tmp/cloudflared`   |
| Restart         | `/etc/init.d/cloudflared restart` |
| Running status  | `/etc/init.d/cloudflared running` |
| Boot status     | `/etc/init.d/cloudflared enabled` |
| Live logs       | `logread -f -e cloudflared`       |
| Version         | `cloudflared --version`           |

# **Persistent filesystem layout**

**JUVISY /**

**usr/bin/**

cloudflared

36.1 MiB

cloudflared.bak

After upgrade

**etc/init.d/**

cloudflared

procd service

**etc/cloudflared/**

token

0600

**root/cloudflared/**

cloudflared.init

install.sh

enable.sh

disable.sh

upgrade.sh

## **Preserve files during firmware upgrades**

Add the necessary paths to `/etc/sysupgrade.conf`, avoiding duplicate entries:

```
for path in \
    /etc/cloudflared/ \
    /etc/init.d/cloudflared \
    /usr/bin/cloudflared \
    /root/cloudflared/
do
    grep -qxF "$path" /etc/sysupgrade.conf ||
        echo "$path" >> /etc/sysupgrade.conf
done
```

Verify:

```
sysupgrade -l | grep cloudflared
```

Keep firmware backups secure because they will contain your tunnel token.

## **Final implementation status**

Native OpenWrt procd integration

AArch64 binary execution confirmed

IPv4 download support

Download timeouts and retries

Offline installation and upgrades

No mandatory stty dependency

Protected tunnel token storage

Automatic crash recovery

Automatic startup on reboot

Upgrade backup and rollback logic

Preservation of service running state

System log integration

**Remaining limitations:** The token-file option is checked automatically by the installer because you haven't supplied that test result yet. The scripts themselves have not been executed on your router. The rollback mechanism checks process availability, not end-to-end tunnel connectivity. I've also deliberately kept cloudflared running as root for compatibility with your customized firmware.

Your hardware has sufficient storage and memory, and there is no reason to use the RPM package or install additional dependencies at this stage.
