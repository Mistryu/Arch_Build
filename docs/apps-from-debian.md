# Apps from my Debian machine

What I use on my current Debian/KDE PC (inventory of 2026-10-26), mapped to
the Arch build. Raw lists: `../debian-inventory/` (outside this repo).

Arch names marked **(check)** were not verified yet. Everything else was
checked on archlinux.org.

## Added to `@stage base` (2026-10-26)

`smartmontools`, `bind` (dig), `traceroute`, `whois`, `lsof`, `usbutils`.

Left out on purpose: `amd-ucode` (the new machine may be Intel; decide
microcode then). `ark` was added later (2026-11-08, `@stage config`) for
KDE's default Compress / Extract entries in Dolphin.

## Later stages (candidates, decide per stage)

**Desktop apps**
- ~~`okular`~~, ~~`gwenview`~~ (done: modules/default-apps), `kcalc`
- `krita` (painting), `xournalpp` (handwritten notes/PDF annotation), `pdfarranger`
- ~~`vlc`~~ (done: mpv default, vlc second), ~~`libreoffice-fresh`~~ (done: modules/default-apps)
- ~~`baobab`~~ (done: Disk Usage Analyzer), `gnome-disk-utility` (check)
- `spectacle` (KDE screenshots, alternative to satty) (check)
- `timeshift` (snapshot decision still open)

**Flatpak (as on Debian)**
- Discord, ~~Spotify~~ (done: official `spotify-launcher`), Steam, Heroic, Prism Launcher, ~~Telegram~~ (done: official `telegram-desktop`), Firefox (maybe not: Brave decided)
- Zotero, Zoom (also Flatpak on Flathub) (check)
- Wireshark: official `wireshark-qt` instead (check)
- Signal: official `signal-desktop` (check)

**Dev tools**
- `clang`, `llvm`, `cmake`, `gdb`, `nasm`, `make` (in base-devel), `pkgconf`
- RISC-V: `riscv64-linux-gnu-gcc`, `riscv64-elf-gcc`, `riscv64-elf-gdb` (check)
- HDL: `iverilog`, `gtkwave` (check)
- `jre-openjdk` (Java), `python-pipx`, `ruby`, `r`, `opam` + OCaml, `sqlite` (check)
- `emacs`, VS Code: `code` (open-source build) or Flatpak `com.visualstudio.code` (check)
- `azure-cli` (check: may be AUR)

**Virtualisation and containers**
- `docker`, `docker-compose`, `docker-buildx` (always `sudo docker`, see the private hardening notes)
- `qemu-desktop`, `libvirt`, `virt-manager`, `dnsmasq`, `libguestfs` (check)
- `tigervnc` (check)

**Network / security tools**
- `nmap`, `tcpdump`, `hashcat`, `wireshark-qt`
- GNS3 + dynamips: AUR or pipx (check), only if still needed

**Third-party (not in the repos, review first)**
- Windscribe, eduVPN client, Claude Desktop, balenaEtcher, betterdiscordctl
- Cisco tools in `/opt`, `ricemood` (npm)

**Shell**
- `zsh` (shell decision open), powerline (replace with `starship`?), `yt-dlp`

**Not carried over**
- KDE Plasma desktop itself (maybe a barebones KDE fallback later), awesome WM,
  kate (disliked), htop (btop), neofetch (fastfetch), nano/vim (Neovim),
  nala/gdebi/tasksel (Debian-only), kwalletmanager (gnome-keyring), orca,
  print-manager (CUPS only if I print).
