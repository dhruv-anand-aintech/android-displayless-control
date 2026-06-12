# Android Displayless Control

Keep controlling an Android phone from a Mac even when the phone screen is off,
broken, or physically inaccessible.

This setup uses:

- ADB over USB for initial setup and recovery
- Magisk `service.d` to keep TCP ADB available after boot
- Tailscale as the private network path
- `scrcpy` for interactive control
- A local `socat` relay so tools can use `127.0.0.1:<port>`

## Security Model

TCP ADB is dangerous if exposed on normal Wi-Fi or cellular interfaces. The
included Magisk service enables ADB on port `5555`, then allows that port only
through Android's Tailscale/VPN interface `tun0` and drops other inbound access
to the same port.

Use this only on a phone you own and control. Keep Tailscale locked down.

## Requirements

On the Mac:

```sh
brew install android-platform-tools scrcpy tailscale socat
```

On the phone:

- USB debugging enabled and authorized for this Mac
- Tailscale installed and signed in
- Magisk/root if you want the boot-persistent service

## One-Time Setup

Connect the phone over USB:

```sh
adb devices -l
scripts/prepare-displayless-phone.sh
scripts/install-magisk-service.sh
```

Open Tailscale on the phone and confirm it is connected:

```sh
scripts/open-tailscale-on-phone.sh
```

Create a local env file with your phone's Tailscale IP or MagicDNS name:

```sh
cat > .phone-remote.env <<'EOF'
PHONE_TAILSCALE_HOST=100.x.y.z
EOF
```

## Control Over Tailscale

```sh
PHONE_LOCAL_ADB_PORT=5556 scripts/control-phone-internet.sh
```

This starts a localhost relay, connects ADB to `127.0.0.1:5556`, and opens a
low-bandwidth `scrcpy` window.

To turn the physical display off while keeping remote control:

```sh
PHONE_LOCAL_ADB_PORT=5556 scripts/control-phone-internet.sh --turn-screen-off
```

## Control Over USB

```sh
scripts/control-phone-usb.sh
```

## Health Checks

```sh
adb devices -l
adb -s 127.0.0.1:5556 shell 'getprop ro.product.model; getprop ro.build.version.release'
adb -s 127.0.0.1:5556 shell 'ip addr show tun0 | grep "inet "'
adb -s 127.0.0.1:5556 shell 'su -c "iptables -S INPUT | grep 5555"'
```

Expected firewall shape:

```text
-A INPUT -i tun0 -p tcp -m tcp --dport 5555 -j ACCEPT
-A INPUT -p tcp -m tcp --dport 5555 -j DROP
```

## Battery-Friendly Mode

For unattended operation:

```sh
scripts/max-battery-settings.sh
```

This disables animations, lowers brightness, shortens the screen timeout,
enables Battery Saver/Doze where supported, disables always-on background
scanning, and restricts background data.

## Recovery

If Tailscale shows the phone online but ADB over `5555` does not work, connect
USB once and run:

```sh
scripts/restart-adb-tcp.sh
```

Then retry:

```sh
PHONE_LOCAL_ADB_PORT=5556 scripts/control-phone-internet.sh
```
