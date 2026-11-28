#!/usr/bin/env bash
set -e

# ==============================================================================
# Dotfiles Installer: Niri + Noctalia Shell + macOS Aesthetics on Fedora
# (Compatible with Fedora Workstation, Silverblue, & Fedora Everything Minimal)
# ==============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

if [ ! -f /etc/fedora-release ]; then
    log_error "This script is intended for Fedora Linux only."
    exit 1
fi

FEDORA_VERSION=$(rpm -E %fedora 2>/dev/null || grep -oP '(?<=VERSION_ID=)[0-9]+' /etc/os-release)
log_info "Detected Fedora release: ${FEDORA_VERSION}"

# Determine dotfiles root directory (local cloned repo or remote raw download)
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
RAW_URL="https://raw.githubusercontent.com/rodwell311/fedora-niri-noctalia/main"

fetch_file() {
    local src="$1"
    local dest="$2"
    mkdir -p "$(dirname "$dest")"
    if [ -f "$DOTFILES_DIR/$src" ]; then
        cp -r "$DOTFILES_DIR/$src" "$dest"
    else
        curl -fsSL "${RAW_URL}/${src}?$(date +%s)" -o "$dest"
    fi
}

# Helper to enable Copr safely with CDN fallback
enable_copr() {
    local copr_name="$1"
    local repo_user="${copr_name%%/*}"
    local repo_project="${copr_name##*/}"
    
    log_info "Enabling Copr repository: ${copr_name}..."
    if ! sudo dnf copr enable -y "${copr_name}" 2>/dev/null; then
        log_warn "Standard Copr enable for ${copr_name} failed. Using direct CDN repo fallback..."
        sudo curl -fsSL "https://copr.fedorainfracloud.org/coprs/${repo_user}/${repo_project}/repo/fedora-${FEDORA_VERSION}/${repo_user}-${repo_project}-fedora-${FEDORA_VERSION}.repo" \
            -o "/etc/yum.repos.d/_copr_${repo_user}-${repo_project}.repo" || true
    fi
}

# 1. Setup Repositories
if [ "$FEDORA_VERSION" -ge 44 ] 2>/dev/null; then
    log_info "Fedora 44+ detected: 'niri' and 'noctalia' are in official repos."
    enable_copr "lionheartp/Hyprland"
else
    log_info "Fedora < 44 detected: enabling upstream Copr repositories..."
    enable_copr "yalter/niri"
    enable_copr "lionheartp/Hyprland"
fi

# 2. Install Core System, Audio, Portals, Shell, Fonts, and Utilities
log_info "Installing compositor, shell, fonts, and base multimedia stack..."
sudo dnf install -y --skip-unavailable \
    niri \
    python3-tkinter \
    greetd \
    accountsservice \
    xdg-desktop-portal \
    xdg-desktop-portal-gnome \
    xdg-desktop-portal-gtk \
    polkit \
    alacritty \
    foot \
    pipewire \
    wireplumber \
    pipewire-pulseaudio \
    pipewire-alsa \
    brightnessctl \
    swayidle \
    swaylock \
    google-noto-sans-fonts \
    google-noto-color-emoji-fonts \
    google-noto-sans-cjk-fonts \
    google-noto-serif-cjk-fonts \
    google-noto-sans-symbols-fonts \
    google-noto-sans-symbols-2-fonts \
    google-noto-sans-arabic-fonts \
    google-noto-sans-devanagari-fonts \
    google-noto-sans-thai-fonts \
    google-noto-sans-khmer-fonts \
    google-noto-sans-myanmar-fonts \
    fira-code-fonts \
    jetbrains-mono-fonts \
    fastfetch \
    zsh \
    zsh-autosuggestions \
    zsh-syntax-highlighting \
    util-linux-user \
    fuse \
    fuse-libs \
    xdg-user-dirs \
    nautilus \
    fontawesome-fonts \
    mesa-dri-drivers \
    vulkan-loader \
    grim \
    slurp \
    tesseract \
    tesseract-langpack-ind \
    tesseract-langpack-ara \
    tesseract-langpack-jpn \
    tesseract-langpack-kor \
    tesseract-langpack-chi_sim \
    tesseract-langpack-chi_tra \
    tesseract-equ \
    wl-clipboard

# Install Noctalia & Greeter packages
sudo dnf install -y --skip-unavailable noctalia noctalia-greeter 2>/dev/null || \
sudo dnf install -y --skip-unavailable noctalia-git noctalia-greeter 2>/dev/null || \
sudo dnf install -y --skip-unavailable noctalia || \
sudo dnf install -y --skip-unavailable noctalia-git

# 3. Install Brave Origin Browser and set as default
if ! command -v brave-origin &>/dev/null && ! command -v brave-browser &>/dev/null; then
    log_info "Installing Brave Origin..."
    curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh || true
fi
xdg-settings set default-web-browser brave-origin.desktop 2>/dev/null || true
xdg-mime default brave-origin.desktop x-scheme-handler/http 2>/dev/null || true
xdg-mime default brave-origin.desktop x-scheme-handler/https 2>/dev/null || true
xdg-mime default brave-origin.desktop text/html 2>/dev/null || true

# 4. Deploy Apple SF Pro & SF Mono Fonts (bundled in repo)
log_info "Installing Apple SF Pro and SF Mono fonts from repo assets..."
mkdir -p "$HOME/.local/share/fonts/SF-Pro" "$HOME/.local/share/fonts/SF-Mono"
for f in SF-Pro-Display-Regular.otf SF-Pro-Display-Bold.otf SF-Pro-Rounded-Regular.otf SF-Pro-Rounded-Bold.otf; do
    fetch_file "assets/fonts/SF-Pro/$f" "$HOME/.local/share/fonts/SF-Pro/$f" || true
done
fetch_file "assets/fonts/SF-Pro/SF-Pro.ttf" "$HOME/.local/share/fonts/SF-Pro/SF-Pro.ttf" || true
for f in SFMono-Regular.otf SFMono-Medium.otf SFMono-Semibold.otf SFMono-Bold.otf SFMono-RegularItalic.otf SFMono-MediumItalic.otf; do
    fetch_file "assets/fonts/SF-Mono/$f" "$HOME/.local/share/fonts/SF-Mono/$f" || true
done
fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true

# 5. Deploy WhiteSur Icon Theme & macOS Cursor Theme
log_info "Installing WhiteSur icon theme and macOS cursor..."
mkdir -p "$HOME/.local/share/icons" "$HOME/.icons"
if [ ! -d "$HOME/.local/share/icons/WhiteSur-dark" ]; then
    rm -rf /tmp/whitesur-icons
    git clone --depth=1 https://github.com/vinceliuice/WhiteSur-icon-theme.git /tmp/whitesur-icons
    cd /tmp/whitesur-icons && ./install.sh -d "$HOME/.local/share/icons" -t default -a
    rm -rf /tmp/whitesur-icons
    cd "$HOME"
fi

if [ ! -d "$HOME/.local/share/icons/macOS" ]; then
    curl -fSL "https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz" -o /tmp/macOS.tar.xz
    tar -xJf /tmp/macOS.tar.xz -C "$HOME/.local/share/icons/"
    tar -xJf /tmp/macOS.tar.xz -C "$HOME/.icons/" 2>/dev/null || true
    rm -f /tmp/macOS.tar.xz
fi

# 6. Deploy Wallpapers and Profile Avatar
log_info "Deploying wallpapers and avatars to ~/Pictures/walls/..."
mkdir -p "$HOME/Pictures/walls"
fetch_file "assets/walls/one.jpg" "$HOME/Pictures/walls/one.jpg"
fetch_file "assets/walls/hiyuk_profile2.jpg" "$HOME/Pictures/walls/hiyuk_profile2.jpg"

# 7. Deploy Starship Prompt & Shell Configurations
log_info "Setting up Starship prompt and Zsh environment..."
if ! command -v starship &>/dev/null; then
    curl -fsSL https://starship.rs/install.sh | sh -s -- --yes --bin-dir "$HOME/.local/bin"
fi

fetch_file ".zshrc" "$HOME/.zshrc"
chmod 644 "$HOME/.zshrc"
fetch_file ".config/starship.toml" "$HOME/.config/starship.toml"
fetch_file ".config/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"

# Set default shell to Zsh for current user
if [ "$SHELL" != "$(which zsh)" ]; then
    chsh -s "$(which zsh)" "$USER" 2>/dev/null || true
fi

# 8. Deploy Dotfiles (.config)
log_info "Deploying config files..."
fetch_file ".config/niri/config.kdl" "$HOME/.config/niri/config.kdl"
mkdir -p "$HOME/.config/niri/config.d" "$HOME/.config/niri/layouts" "$HOME/.config/niri/backups"
for f in 00-env.kdl 10-input.kdl 20-layout.kdl 30-animations.kdl 40-rules.kdl 50-autostart.kdl 60-binds.kdl; do
    fetch_file ".config/niri/config.d/$f" "$HOME/.config/niri/config.d/$f"
done
fetch_file ".config/niri/layouts/macos.kdl" "$HOME/.config/niri/layouts/macos.kdl"
fetch_file ".config/niri/layouts/windows11.kdl" "$HOME/.config/niri/layouts/windows11.kdl"
mkdir -p "$HOME/.config/noctalia/layouts" "$HOME/.config/noctalia/backups"
for f in 00-theme.toml 10-system.toml 20-widgets.toml layout.toml; do
    fetch_file ".config/noctalia/$f" "$HOME/.config/noctalia/$f"
done
fetch_file ".config/noctalia/layouts/macos.toml" "$HOME/.config/noctalia/layouts/macos.toml"
fetch_file ".config/noctalia/layouts/windows11.toml" "$HOME/.config/noctalia/layouts/windows11.toml" 
fetch_file ".config/noctalia/icons/fedora.svg" "$HOME/.config/noctalia/icons/fedora.svg"
fetch_file ".config/noctalia/icons/windows11.svg" "$HOME/.config/noctalia/icons/windows11.svg"
fetch_file ".config/noctalia/palettes/CatppuccinCustom.json" "$HOME/.config/noctalia/palettes/CatppuccinCustom.json"
fetch_file ".config/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"
fetch_file ".config/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
fetch_file ".config/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
fetch_file ".config/pipewire/pipewire-pulse.conf.d/50-block-source-volume.conf" "$HOME/.config/pipewire/pipewire-pulse.conf.d/50-block-source-volume.conf"
fetch_file ".local/state/noctalia/settings.toml" "$HOME/.local/state/noctalia/settings.toml"
for f in panel.luau plugin.toml notes.luau launcher.luau dirs.luau; do
    fetch_file ".local/state/noctalia/plugins/materialized/official/notes/$f" "$HOME/.local/state/noctalia/plugins/materialized/official/notes/$f" || true
done
mkdir -p "$HOME/.local/share/noctalia/plugins/calendar"
fetch_file ".local/share/noctalia/plugins/catalog.toml" "$HOME/.local/share/noctalia/plugins/catalog.toml"
fetch_file ".local/share/noctalia/plugins/calendar/plugin.toml" "$HOME/.local/share/noctalia/plugins/calendar/plugin.toml"
fetch_file ".local/share/noctalia/plugins/calendar/launcher.luau" "$HOME/.local/share/noctalia/plugins/calendar/launcher.luau"
mkdir -p "$HOME/.local/share/noctalia/plugins/keybind-editor"
fetch_file ".local/share/noctalia/plugins/keybind-editor/plugin.toml" "$HOME/.local/share/noctalia/plugins/keybind-editor/plugin.toml"
fetch_file ".local/share/noctalia/plugins/keybind-editor/launcher.luau" "$HOME/.local/share/noctalia/plugins/keybind-editor/launcher.luau"
mkdir -p "$HOME/.local/share/noctalia/plugins/layout-switcher"
fetch_file ".local/share/noctalia/plugins/layout-switcher/plugin.toml" "$HOME/.local/share/noctalia/plugins/layout-switcher/plugin.toml"
fetch_file ".local/share/noctalia/plugins/layout-switcher/launcher.luau" "$HOME/.local/share/noctalia/plugins/layout-switcher/launcher.luau" 
fetch_file ".config/niri/noctalia.kdl" "$HOME/.config/niri/noctalia.kdl"
fetch_file ".config/alacritty/themes/noctalia.toml" "$HOME/.config/alacritty/themes/noctalia.toml"
fetch_file ".config/btop/btop.conf" "$HOME/.config/btop/btop.conf"
fetch_file ".config/btop/themes/noctalia.theme" "$HOME/.config/btop/themes/noctalia.theme"
fetch_file ".config/cava/config" "$HOME/.config/cava/config"
for f in bar_spectrum.frag northern_lights.frag pass_through.vert; do
    fetch_file ".config/cava/shaders/$f" "$HOME/.config/cava/shaders/$f"
done
for f in netbird.desktop com.abdownloadmanager.desktop com.cloudflare.WarpTaskbar.desktop; do
    fetch_file ".config/autostart/$f" "$HOME/.config/autostart/$f" || true
done

# 9. Set GNOME / GTK System Settings
gsettings set org.gnome.desktop.interface gtk-theme 'WhiteSur-Dark'
gsettings set org.gnome.desktop.interface icon-theme 'WhiteSur-dark'
gsettings set org.gnome.desktop.interface cursor-theme 'macOS'
gsettings set org.gnome.desktop.interface cursor-size 22
gsettings set org.gnome.desktop.interface font-name 'SF Pro Display 11'
gsettings set org.gnome.desktop.interface document-font-name 'SF Pro Text 11'
gsettings set org.gnome.desktop.interface monospace-font-name 'SF Mono 11'

mkdir -p "$HOME/.icons/default"
cat << 'EOF' > "$HOME/.icons/default/index.theme"
[Icon Theme]
Name=Default
Comment=Default Cursor Theme
Inherits=macOS
EOF

# 10. Configure User Directories
log_info "Setting up XDG user directories and icons..."
mkdir -p "$HOME/Desktop" "$HOME/Documents" "$HOME/Documents/QuickNotes" "$HOME/Downloads" "$HOME/Music" "$HOME/Pictures" "$HOME/Videos" "$HOME/Templates" "$HOME/Public"

printf "%s\n" \
    "XDG_DESKTOP_DIR=\"\$HOME/Desktop\"" \
    "XDG_DOWNLOAD_DIR=\"\$HOME/Downloads\"" \
    "XDG_TEMPLATES_DIR=\"\$HOME/Templates\"" \
    "XDG_PUBLICSHARE_DIR=\"\$HOME/Public\"" \
    "XDG_DOCUMENTS_DIR=\"\$HOME/Documents\"" \
    "XDG_MUSIC_DIR=\"\$HOME/Music\"" \
    "XDG_PICTURES_DIR=\"\$HOME/Pictures\"" \
    "XDG_VIDEOS_DIR=\"\$HOME/Videos\"" > "$HOME/.config/user-dirs.dirs"

# 11. Configure Greetd + Noctalia Greeter
if command -v noctalia-greeter-session &>/dev/null || [ -f /usr/bin/noctalia-greeter-session ]; then
    log_info "Configuring greetd for Noctalia Greeter..."
    GREETER_BIN=$(command -v noctalia-greeter-session 2>/dev/null || echo "/usr/bin/noctalia-greeter-session")
    
    if ! id "greeter" &>/dev/null; then
        sudo useradd -r -M -G video,input,render -s /sbin/nologin greeter 2>/dev/null || true
    else
        sudo usermod -aG video,input,render greeter 2>/dev/null || true
    fi

    sudo mkdir -p /var/lib/noctalia-greeter
    sudo chown -R greeter:greeter /var/lib/noctalia-greeter 2>/dev/null || true

    sudo mkdir -p /etc/greetd
    if [ -f /etc/greetd/config.toml ]; then
        sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.bak
    fi

    sudo tee /etc/greetd/config.toml > /dev/null << EOF
[terminal]
vt = 1

[default_session]
command = "${GREETER_BIN}"
user = "greeter"
EOF
    log_success "Greetd configured to use Noctalia Greeter (${GREETER_BIN})"

    sudo systemctl enable accounts-daemon.service 2>/dev/null || true
    sudo systemctl set-default graphical.target 2>/dev/null || true

    log_info "Enabling greetd service..."
    for dm in gdm sddm lightdm; do
        if systemctl is-enabled --quiet $dm.service 2>/dev/null; then
            log_warn "Disabling $dm.service..."
            sudo systemctl disable $dm.service
        fi
    done
    sudo systemctl enable greetd.service
    log_success "greetd.service enabled with graphical.target default."
fi

# 12. Polkit Rule for NetworkManager (Allow Wi-Fi scanning & control without password prompts)
log_info "Configuring Polkit rule for NetworkManager..."
sudo tee /etc/polkit-1/rules.d/50-networkmanager.rules > /dev/null << 'EOF'
polkit.addRule(function(action, subject) {
    if (action.id.indexOf("org.freedesktop.NetworkManager.") == 0 && subject.isInGroup("wheel")) {
        return polkit.Result.YES;
    }
});
EOF
log_success "Polkit NetworkManager rule created."

# 13. Battery Alert, OCR Utilities, and Smart Media-Aware Idle Automation
log_info "Configuring battery alert, OCR utilities, and media-aware idle guard..."
mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
fetch_file "scripts/battery-alert.sh" "$HOME/.local/bin/battery-alert.sh"
chmod +x "$HOME/.local/bin/battery-alert.sh"
fetch_file "scripts/ocr-snip.sh" "$HOME/.local/bin/ocr-snip.sh"
chmod +x "$HOME/.local/bin/ocr-snip.sh"
fetch_file "scripts/reading-mode-toggle" "$HOME/.local/bin/reading-mode-toggle"
chmod +x "$HOME/.local/bin/reading-mode-toggle"
ln -sf "$HOME/.local/bin/reading-mode-toggle" "$HOME/.local/bin/mode-baca"
fetch_file "scripts/layout-switch" "$HOME/.local/bin/layout-switch"
chmod +x "$HOME/.local/bin/layout-switch"
ln -sf "$HOME/.local/bin/layout-switch" "$HOME/.local/bin/noctalia-layout-toggle"  
fetch_file "scripts/media-idle-guard.sh" "$HOME/.local/bin/media-idle-guard.sh"
chmod +x "$HOME/.local/bin/media-idle-guard.sh"
fetch_file "scripts/reset-mic-state.sh" "$HOME/.local/bin/reset-mic-state.sh"
chmod +x "$HOME/.local/bin/reset-mic-state.sh"
fetch_file "scripts/noctalia-notes" "$HOME/.local/bin/noctalia-notes"
chmod +x "$HOME/.local/bin/noctalia-notes"
fetch_file ".local/share/applications/noctalia-notes.desktop" "$HOME/.local/share/applications/noctalia-notes.desktop"
fetch_file "scripts/noctalia-calendar-event" "$HOME/.local/bin/noctalia-calendar-event"
chmod +x "$HOME/.local/bin/noctalia-calendar-event"
ln -sf "$HOME/.local/bin/noctalia-calendar-event" "$HOME/.local/bin/add-event"
ln -sf "$HOME/.local/bin/noctalia-calendar-event" "$HOME/.local/bin/cal-event"
mkdir -p "$HOME/.local/share/calendars/personal"
mkdir -p "$HOME/.local/share/applications"
fetch_file ".local/share/applications/noctalia-calendar-event.desktop" "$HOME/.local/share/applications/noctalia-calendar-event.desktop"
mkdir -p "$HOME/.local/share/niri-keybind-editor"
fetch_file ".local/share/niri-keybind-editor/niri_keybind_editor.py" "$HOME/.local/share/niri-keybind-editor/niri_keybind_editor.py"
chmod 644 "$HOME/.local/share/niri-keybind-editor/niri_keybind_editor.py"
fetch_file "scripts/niri-keybind-editor" "$HOME/.local/bin/niri-keybind-editor"
chmod +x "$HOME/.local/bin/niri-keybind-editor"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
fetch_file ".config/systemd/user/battery-alert.service" "$HOME/.config/systemd/user/battery-alert.service"
fetch_file ".config/systemd/user/battery-alert.timer" "$HOME/.config/systemd/user/battery-alert.timer"
fetch_file ".config/systemd/user/swayidle-idle.service" "$HOME/.config/systemd/user/swayidle-idle.service"
fetch_file ".config/systemd/user/swayidle-sleep.service" "$HOME/.config/systemd/user/swayidle-sleep.service"
fetch_file ".config/systemd/user/media-idle-guard.service" "$HOME/.config/systemd/user/media-idle-guard.service"
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable --now battery-alert.timer 2>/dev/null || true
systemctl --user enable --now swayidle-idle.service swayidle-sleep.service media-idle-guard.service 2>/dev/null || true
log_success "Battery alert, OCR, and smart media-aware idle guard deployed."

# 14. Fix GTK Dialog Size & ONLYOFFICE Portal Integration
log_info "Configuring sensible GTK file-chooser window size..."
command -v dconf &>/dev/null && dconf write /org/gtk/settings/file-chooser/window-size "(860, 560)" || true
if [ -f /usr/share/applications/onlyoffice-desktopeditors.desktop ]; then
    mkdir -p "$HOME/.local/share/applications"
    cp /usr/share/applications/onlyoffice-desktopeditors.desktop "$HOME/.local/share/applications/"
    sed -i 's|Exec=/usr/bin/onlyoffice-desktopeditors|Exec=/usr/bin/onlyoffice-desktopeditors --xdg-desktop-portal|g' "$HOME/.local/share/applications/onlyoffice-desktopeditors.desktop"
fi

# 15. Verification & Live Restart
if command -v niri &>/dev/null; then
    niri validate 2>/dev/null && log_success "Niri config validation passed." || log_warn "Niri config syntax check returned warnings."
fi

if [ -n "$WAYLAND_DISPLAY" ]; then
    killall -9 noctalia 2>/dev/null || pkill -x noctalia 2>/dev/null || true
    nohup noctalia >/dev/null 2>&1 &
    niri msg action reload-config 2>/dev/null || true
fi

echo ""
log_success "Dotfiles setup complete! All desktop configurations, wallpapers, and styles are applied."