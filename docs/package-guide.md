# Package guide

What each package I actively use (`[user]` in `packages.txt`) is for, with
its most common uses. The cheat sheet's Packages tab (SUPER+/, last tab)
shows the matching section next to a package.

Format (read by `config/quickshell/apps/Cheatsheet/packages-data`): a
`## <package>` heading, one sentence, then up to three `- \`command\`: what it does` lines.
Keys and shortcuts belong in `docs/shortcuts.md`, not here.

## git
Version control: keeps the history of every file in a project.
- `git status`: what changed since the last commit
- `git add -A && git commit -m "message"`: save all changes as one commit
- `git log --oneline -10`: the last 10 commits, one line each

## openssh
Secure remote login and file transfer; git uses it to talk to GitHub.
- `ssh user@host`: open a shell on another machine
- `scp file user@host:~/`: copy a file to another machine
- `ssh-keygen -t ed25519`: make a new key pair (for GitHub, servers)

## man-db
The manual reader.
- `man rsync`: the full manual of a command (q quits, / searches)
- `man -k password`: find manuals whose summary mentions a word

## wget
Downloads files; good for big ones, resumes when the connection breaks.
- `wget <url>`: download a file into the current folder
- `wget -c <url>`: continue a download that stopped

## curl
Talks to web servers: downloads, web APIs, checking a URL.
- `curl -LO <url>`: download a file, keeping its name
- `curl wttr.in`: print a web page / API answer (here: the weather)
- `curl -I <url>`: only the response headers (is the site up? redirects?)

## rsync
Copies and syncs folders; on a second run it copies only what changed.
- `rsync -avh src/ dest/`: copy a folder (archive mode, shows progress)
- `rsync -avh --delete src/ dest/`: make dest an exact mirror of src
- `rsync -avh folder/ user@host:backup/`: copy over SSH

## jq
Reads JSON: pretty-prints, filters, picks out values.
- `jq . file.json`: pretty-print with colours
- `jq '.name' file.json`: print one field
- `hyprctl -j clients | jq '.[].class'`: the class of every open window

## unzip
Extracts .zip archives.
- `unzip file.zip`: extract here
- `unzip file.zip -d folder`: extract into a folder
- `unzip -l file.zip`: list the contents without extracting

## zip
Creates .zip archives.
- `zip -r archive.zip folder`: pack a folder
- `zip archive.zip a.txt b.txt`: pack single files

## 7zip
Packs and unpacks almost any archive: 7z, zip, rar, tar, iso.
- `7z x archive.7z`: extract (keeps folders)
- `7z a archive.7z folder`: pack a folder (strong compression)
- `7z l archive.rar`: list the contents

## btop
Live system monitor: CPU, RAM, disks, network, processes.
- `btop`: open it (also SUPER+SHIFT+T, or click CPU / RAM in the bar)
- In btop: `f` filter processes, `k` kill the selected one, `q` quit

## fastfetch
One-screen summary of the system.
- `fastfetch`: OS, kernel, CPU, GPU, RAM, uptime, packages

## smartmontools
Disk health (SMART data the disk keeps about itself).
- `sudo smartctl -a /dev/nvme0`: full health report of the first NVMe disk
- `sudo smartctl -H /dev/sda`: quick pass / fail verdict

## bind
DNS tools; `dig` looks up a domain's records.
- `dig archlinux.org`: its IP address (A record)
- `dig MX gmail.com +short`: its mail servers, short answer

## traceroute
Shows every hop between this machine and a host.
- `traceroute archlinux.org`: where the connection goes and where it is slow

## whois
Who owns a domain or an IP address.
- `whois archlinux.org`: registrar, dates, owner (if public)

## lsof
Which process has a file or a network port open.
- `lsof -i :8080`: who uses port 8080
- `lsof +D ~/Downloads`: what has files open in a folder (can't unmount?)

## usbutils
USB device list.
- `lsusb`: every USB device with its ID
- `lsusb -t`: as a tree (which hub, which speed)

## pciutils
PCI device list: graphics card, Wi-Fi card, NVMe drives.
- `lspci`: every PCI device
- `lspci -k`: with the kernel driver in use (is the right GPU / Wi-Fi driver loaded?)

## bluez-utils
Bluetooth from the terminal (the GUI is blueman).
- `bluetoothctl devices`: known devices
- `bluetoothctl connect AA:BB:CC:DD:EE:FF`: connect one

## hyprpicker
Picks a colour from anywhere on the screen and copies its code.
- SUPER+CTRL+PRINT: pick a colour (click), its hex code is in the clipboard

## kitty
The terminal.
- SUPER+RETURN: new terminal window
- `kitty +kitten themes`: browse kitty's own colour themes (ours come from themectl)
- Ctrl+Shift+F5: reload kitty.conf after editing it

## konsole
KDE Plasma's terminal (only with the optional Plasma desktop). Also a spare
terminal when kitty's config is broken: `konsole` from any launcher or TTY session.
- Ctrl+Shift+T: new tab; Ctrl+Shift+N: new window

## neovim
The editor, set up as LazyVim.
- `nvim file.txt`: open a file (SUPER+SHIFT+N opens Neovim alone)
- `:Tutor`: the built-in 30-minute lesson
- `nvim +LazyExtras`: turn on support for more languages

## nwg-look
Settings window for GTK apps (theme, icons, cursor, font).
- `nwg-look`: open it; themectl already sets these, use it to check them

## qt6ct
Settings window for Qt apps.
- `qt6ct`: open it; themectl sets style, colours and icons there

## pavucontrol
Volume mixer with every app and device.
- Click the speaker in the bar: outputs; the mic: inputs
- Playback tab: volume per app; Output Devices: pick the default

## nm-connection-editor
Full network settings (Wi-Fi details, VPN, certificates).
- Click the network icon in the bar
- `nmtui`: the same in the terminal

## blueman
Runs in the background and asks for the code when a device needs one to pair.
Everyday use is in the system panel: click the Bluetooth icon in the bar.
- Its own window: right-click that icon, or `a` on the panel's Bluetooth page
- Search, pair, then right-click a device for audio profile options

## satty
Screenshot editor: arrows, text, blur, crop.
- PRINT: area screenshot opens in satty; Enter copies, Ctrl+S saves

## dolphin
The file manager.
- SUPER+SHIFT+F: open it
- `dolphin .`: open the current folder
- Shift+F4: kitty, opened in the folder you're looking at

## nwg-displays
Monitor layout GUI (arrange, resolution, scale).
- `nwg-displays`: drag screens into place, Apply

## seahorse
Manages the password keyring (Brave, git, Wi-Fi passwords).
- `seahorse`: right-click "Login" keyring, Change Password

## brave-bin
The web browser.
- SUPER+SHIFT+B: open it; SUPER+SHIFT+ALT+B private window
- `brave://settings/appearance`: theme, toolbar

## paru
Installs and updates packages from the official repos and the AUR.
- `paru -Syu`: update the whole system, AUR included
- `paru -Ss name`: search the repos and the AUR
- `paru -Gp name`: print a package's PKGBUILD (read it before installing)
- `aur-check` runs by itself before every AUR build and asks when something is
  unusual (modules/updates/README.md, "AUR check")

## wev
Shows what Hyprland receives from the keyboard and mouse.
- `wev`: press a key, read its name (for writing keybindings)

## mpv
The default video / audio player (minimal, keyboard driven).
- `mpv video.mkv`: play a file
- In mpv: Space pause, ← → seek 5 s, `f` fullscreen, `q` quit

## vlc
Second player for unusual files.
- Dolphin: right-click a file, Open with VLC
- Media > Open Network Stream: play a URL

## libreoffice-fresh
Office suite: Writer (documents), Calc (spreadsheets), Impress (slides).
- Double-click a .docx / .xlsx / .pptx to open it
- `libreoffice --headless --convert-to pdf file.docx`: convert to PDF

## okular
The PDF viewer; fills in forms, adds notes and signatures.
- Double-click a PDF
- F6: annotation tools (highlight, notes)

## gwenview
The image viewer; crops, rotates, shows EXIF data.
- Double-click an image; ← → next / previous
- `C` crop, Ctrl+R / Ctrl+L rotate right / left

## ark
Archive manager behind Dolphin's Compress / Extract.
- Dolphin: right-click a folder, Compress
- Dolphin: right-click an archive, Extract here

## baobab
Disk Usage Analyzer: what fills the disk, as a ring chart.
- Open it from the launcher, choose a folder or disk, click rings to zoom in

## flatpak
Apps from Flathub (sandboxed), for apps not in the repos.
- `flatpak search discord`: find an app
- `flatpak install flathub com.discordapp.Discord`: install it
- `flatpak update`: update all Flatpak apps

## ripgrep
Searches text inside files, fast (skips .gitignore'd files).
- `rg "TODO"`: every line with TODO in this folder and below
- `rg -i theme -t lua`: case-insensitive, only in Lua files
- `rg -l pattern`: just the names of the matching files

## fd
Finds files by name, fast.
- `fd config`: files whose name contains "config"
- `fd -e mp4 ~/Pictures`: every .mp4 under ~/Pictures
- `fd -H .env`: include hidden files

## fzf
Fuzzy finder: pick anything from a list by typing parts of it.
- Ctrl+R: search the shell history
- Ctrl+T: insert a file path; Alt+C: jump into a folder
- `nvim $(fzf)`: pick a file and open it

## lazygit
Git in a terminal window: see changes, stage, commit, push.
- `lazygit`: open it in a repo (Space g g inside Neovim)
- In lazygit: Space stage a file, `c` commit, `P` push

## yazi
File manager in the terminal, with previews.
- `y`: open it; quitting with q leaves you in its folder
- In yazi: Space select, `y` copy, `p` paste, `d` trash

## eza
`ls` with colours, icons and git status (it is what `ls` runs).
- `ls`, `ll`, `la`: list, long list with git status, with hidden files
- `lt`: tree view, two levels deep

## bat
`cat` with syntax colours and line numbers (it is what `cat` runs).
- `cat file.lua`: print with colours
- `bat file.lua`: the same in a pager (scroll, / search)

## zoxide
`cd` that remembers folders (it is what `cd` runs).
- `cd arch`: jump to a folder you visited whose path contains "arch"
- `cdi`: pick from the remembered folders
- `cd ..`, `cd -`: work as usual

## tealdeer
Short practical examples for a command.
- `tldr tar`: the most common tar commands
- `tldr --update`: refresh the pages (also happens by itself)

## plocate
Finds any file on the disk instantly (from a daily index).
- `locate hyprland.lua`: every path containing that name
- `locate -i readme | head`: case-insensitive, first matches

## github-cli
GitHub from the terminal.
- `gh auth login`: sign in once
- `gh repo view --web`: open this repo on GitHub
- `gh pr create`: open a pull request from this branch

## snapper
Btrfs snapshots of the system; one is made before and after every update.
- `sudo snapper -c root list`: all snapshots with number, date and what made them
- `sudo snapper -c root status 41..42`: which files an update (pre 41, post 42) changed
- `sudo snapper -c root undochange 41..42`: put those files back as they were before

## btrfs-assistant
Snapper in a window: browse, compare and restore snapshots.
- Open it from the launcher; Snapper tab: list, Browse/Restore, Diff

## arch-audit
Lists installed packages with known vulnerabilities (CVEs) and whether an update fixes them.
- `arch-audit`: every affected package with severity
- `arch-audit -u`: only the ones an update already fixes (update now)

## spotify-launcher
Starts Spotify. The first start downloads Spotify's own app into your home
folder and checks its signature; later starts keep it up to date.
- Open it from the launcher (SUPER+SPACE), then log in once
- It can play without a window: `modules/spotify/README.md`

## telegram-desktop
Telegram messenger.
- Open it from the launcher and scan the code with your phone

## signal-desktop
Signal on the computer.
- Phone: Settings > Linked devices > scan the code

## discord
Chat, voice and video.
- Open it from the launcher

## firefox
The second browser, beside Brave.
- `firefox --private-window`: a private window

## zotero
Collects papers and writes the bibliography.
- Its browser add-on (zotero.org/download) saves a source with one click
- LaTeX: right click a collection > Export > BibTeX

## xournalpp
Handwritten notes, and writing on PDFs.
- File > Annotate PDF, then File > Export as PDF

## pdfarranger
Merge, split, turn and sort PDF pages by dragging.
- Import several files, sort the pages, save as a new PDF

## impression
Writes an ISO or IMG file to a USB stick. **Everything on the stick is erased.**
- Choose the image, choose the stick, Write

## krita
Drawing and painting, made for a pen.
- Tab: hide / show all panels

## gimp
Photo editing.
- File > Export As: save as PNG or JPG (Save makes GIMP's own .xcf)

## texlive-basic
LaTeX: documents from text files.
- `latexmk -pdf paper.tex`: build it completely, bibliography included
- `latexmk -pdf -pvc paper.tex`: again after every save
- `latexmk -c`: remove the helper files

## clang
C / C++ compiler and tools.
- `clang -Wall -g main.c -o main`: compile with warnings
- `clang-format -i main.c`: tidy the code

## cmake
Builds C / C++ projects.
- `cmake -B build && cmake --build build`: configure and build

## jdk25-openjdk
Java 25.
- `java Main.java`: run a single file
- `archlinux-java status`: which versions there are; `sudo archlinux-java set <name>`: switch

## ruby
The Ruby language.
- `ruby script.rb`, `irb`: try something out
- `gem install --user-install <name>`: a library, only for you

## visual-studio-code-bin
Microsoft's VS Code.
- `code .`: open this folder
- `code --list-extensions`: installed extensions

## wireshark-qt
Shows network traffic packet by packet.
- `sudo tcpdump -i any -w trace.pcap`, then open trace.pcap: capturing needs root, looking doesn't
- Filter: `dns`, `tcp.port == 443`, `ip.addr == 10.0.0.5`

## nmap
Finds devices and open ports. Only in networks you may test.
- `nmap -sn 10.0.0.0/24`: which devices are there
- `nmap -sV <address>`: which services answer

## tcpdump
Network traffic in the terminal.
- `sudo tcpdump -i any port 53`: name lookups, live

## hashcat
Tests how strong password hashes are (your own).
- `hashcat -I`: does it see the GPU?
- `hashcat -b -m 0`: a short speed test

## docker
Containers. Always with sudo: whoever may use docker without it is root in practice.
- `sudo docker run --rm -it debian bash`: a throw-away Debian
- `sudo docker ps -a`, `sudo docker system prune`: what is there; tidy up
- `-p 127.0.0.1:8080:80`: reachable only from this computer. **Without `127.0.0.1` Docker opens the port past the firewall**

## docker-compose
Several containers from one `compose.yaml`.
- `sudo docker compose up -d`, `sudo docker compose logs -f`, `sudo docker compose down`

## virt-manager
Virtual machines (QEMU/KVM). It asks for the password when it connects; no
need to join the libvirt group, which is root in practice.
- New machine: installer image, 4-6 GB memory, 3-4 cores, then "Customize" > Firmware: UEFI
- Keep the disks in `/var/lib/libvirt/images`, on btrfs a subvolume of its own with `chattr +C`: not in snapshots, not scattered
- In a Linux machine: `qemu-guest-agent` (clean shutdown), `spice-vdagent` (clipboard)
- `sudo virsh list --all`: the machines in the terminal

## steam
Games.
- Settings > Storage: add the folder in ~/Games, it is in no snapshot
- Compatibility > Proton: for Windows games

## prismlauncher
Minecraft with several versions and mod packs side by side.
- Add Instance: a version or a mod pack

## com.heroicgameslauncher.hgl
Games from Epic, GOG and Amazon.
- Log in to the shop, then install from the library

## us.zoom.Zoom
Video calls.
- `flatpak run us.zoom.Zoom`, or from the launcher
- It only runs as an old X11 app, so it needs the screen's scale once, or it is
  tiny: `flatpak override --user --env=QT_SCREEN_SCALE_FACTORS=1.6 us.zoom.Zoom`
  (use the scale of your screen, then restart Zoom)
