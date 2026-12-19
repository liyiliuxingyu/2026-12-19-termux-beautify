#!/data/data/com.termux/files/usr/bin/bash
# Termux 一键美化脚本（整合修复版 + Oh My Zsh + 编程字体）
# 用法：在 Termux 里执行 bash termux-beautify.sh
# 已整合：apt 的 liblz4.so.1 缺失修复、termux-am 广播修复、存储快捷方式、
#         Oh My Zsh、JetBrains Mono Nerd Font 编程字体、zsh/Starship 配置

set -u

if [ -z "${TERMUX_VERSION:-}" ] && [ "${PREFIX:-}" != "/data/data/com.termux/files/usr" ]; then
  echo "请在 Termux App 里运行这个脚本（不是 Ubuntu 环境）。" >&2
  exit 1
fi

say()  { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[!] %s\033[0m\n' "$*"; }
apt_works() { apt --version >/dev/null 2>&1; }

say "1/9 检查并修复 apt 依赖"
if ! apt_works; then
  # 新版 liblz4 只提供 liblz4.so，旧版 apt 还依赖 liblz4.so.1
  if [ ! -e "$PREFIX/lib/liblz4.so" ]; then
    printf '补齐 liblz4.so ...\n'
    base64 -d <<'LZ4B64' | gzip -dc > "$PREFIX/lib/liblz4.so"
__LIBLZ4_B64__
LZ4B64
    chmod 644 "$PREFIX/lib/liblz4.so"
  fi
  ln -sf liblz4.so "$PREFIX/lib/liblz4.so.1"
fi

if ! apt_works; then
  warn "apt 仍然无法运行，报错如下："
  apt --version 2>&1 || true
  exit 1
fi

BACKUP="$HOME/.termux-beautify-backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"
backup_file() {
  if [ -f "$1" ]; then
    cp -a "$1" "$BACKUP/" 2>/dev/null || true
  fi
}

say "2/9 更新软件源并安装组件（第一次会比较慢）"
if ! pkg update -y >/dev/null 2>&1; then
  warn "pkg update 失败，可能是镜像源访问不通。"
  warn "可以退出后执行 termux-change-repo 换成国内源，再重新运行本脚本。"
  exit 1
fi

if ! pkg install -y termux-am zsh git curl starship xz-utils; then
  warn "核心组件安装失败，请检查网络后重试。"
  exit 1
fi

for p in zsh-autosuggestions zsh-syntax-highlighting eza bat fzf zoxide fastfetch; do
  if ! pkg install -y "$p" >/dev/null 2>&1; then
    warn "可选组件 $p 没装上，已跳过，不影响主要效果。"
  fi
done

say "3/9 初始化存储权限和快捷方式"
if [ ! -d "$HOME/storage/shared" ]; then
  command -v termux-setup-storage >/dev/null 2>&1 && termux-setup-storage >/dev/null 2>&1 || true
fi
mkdir -p "$HOME/storage"
link_storage() {
  if [ ! -e "$HOME/storage/$1" ] && [ ! -L "$HOME/storage/$1" ]; then
    ln -sfn "$2" "$HOME/storage/$1" 2>/dev/null || true
  fi
}
link_storage shared /sdcard
link_storage downloads /sdcard/Download
link_storage dcim /sdcard/DCIM
link_storage documents /sdcard/Documents
link_storage pictures /sdcard/Pictures
link_storage music /sdcard/Music
link_storage movies /sdcard/Movies
if [ ! -r /sdcard/Download ]; then
  warn "还没拿到存储权限：如果刚才弹出授权框，请点允许；没弹出就到"
  warn "系统设置 → 应用 → Termux → 权限 里允许存储/文件权限。"
fi

say "4/9 安装 Oh My Zsh"
OMZ_DIR="$HOME/.oh-my-zsh"
if [ -f "$OMZ_DIR/oh-my-zsh.sh" ]; then
  echo "已安装 Oh My Zsh，跳过。"
else
  OMZ_TMP="$HOME/.oh-my-zsh.tmp.$$"
  rm -rf "$OMZ_TMP"
  OMZ_OK=0
  for url in https://github.com/ohmyzsh/ohmyzsh.git https://gitee.com/mirrors/oh-my-zsh.git; do
    echo "尝试从 $url 克隆..."
    if git clone --depth=1 "$url" "$OMZ_TMP" >/dev/null 2>&1; then
      if [ -e "$OMZ_DIR" ]; then
        mv "$OMZ_DIR" "$BACKUP/oh-my-zsh-old" 2>/dev/null || true
      fi
      mv "$OMZ_TMP" "$OMZ_DIR"
      OMZ_OK=1
      break
    fi
    rm -rf "$OMZ_TMP"
  done
  if [ "$OMZ_OK" != "1" ]; then
    warn "Oh My Zsh 安装失败（网络问题），已跳过；zsh 和 Starship 仍可正常使用。"
  fi
fi

say "5/9 安装编程字体（JetBrains Mono Nerd Font）"
mkdir -p "$HOME/.termux"
backup_file "$HOME/.termux/font.ttf"
FONT_TMP="$HOME/.termux/font.ttf.download"
FONT_OK=0
rm -f "$FONT_TMP"
FONT_DONE=0
for font_url in \
    "http://127.0.0.1:8765/JetBrainsMonoNerdFontMono-Regular.ttf" \
    "https://raw.githubusercontent.com/liyiliuxingyu/2026-12-19-termux-beautify/main/assets/JetBrainsMonoNerdFontMono-Regular.ttf"; do
  if curl -fsSL --max-time 90 -o "$FONT_TMP" "$font_url" 2>/dev/null \
     && [ "$(wc -c < "$FONT_TMP" 2>/dev/null || echo 0)" -gt 500000 ]; then
    FONT_OK=1
    FONT_DONE=1
    break
  fi
  rm -f "$FONT_TMP"
done
if [ "$FONT_DONE" != "1" ]; then
  rm -f "$FONT_TMP"
  warn "本机/仓库字体下载失败，尝试从 GitHub Release 下载（可能较慢）..."
  FONT_ARCHIVE="$PREFIX/tmp/JetBrainsMono.tar.xz"
  if curl -fsSL --max-time 180 -o "$FONT_ARCHIVE" \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz" \
     && tar -xJf "$FONT_ARCHIVE" -C "$PREFIX/tmp" JetBrainsMonoNerdFontMono-Regular.ttf >/dev/null 2>&1; then
    mv "$PREFIX/tmp/JetBrainsMonoNerdFontMono-Regular.ttf" "$FONT_TMP"
    FONT_OK=1
  fi
  rm -f "$FONT_ARCHIVE" "$PREFIX/tmp/JetBrainsMonoNerdFontMono-Regular.ttf"
fi
if [ "$FONT_OK" = "1" ]; then
  mv "$FONT_TMP" "$HOME/.termux/font.ttf"
  echo "字体已安装到 ~/.termux/font.ttf"
else
  rm -f "$FONT_TMP"
  warn "编程字体没装上，已跳过（不影响其他美化）。"
fi

say "6/9 设置配色（Catppuccin Mocha 暗色）"
backup_file "$HOME/.termux/colors.properties"
cat > "$HOME/.termux/colors.properties" <<'EOF'
background=#1e1e2e
foreground=#cdd6f4
cursor=#f5e0dc
color0=#45475a
color1=#f38ba8
color2=#a6e3a1
color3=#f9e2af
color4=#89b4fa
color5=#f5c2e7
color6=#94e2d5
color7=#bac2de
color8=#585b70
color9=#f38ba8
color10=#a6e3a1
color11=#f9e2af
color12=#89b4fa
color13=#f5c2e7
color14=#94e2d5
color15=#a6adc8
EOF

say "7/9 配置附加按键"
backup_file "$HOME/.termux/termux.properties"
touch "$HOME/.termux/termux.properties"
if ! grep -q '^[[:space:]]*extra-keys' "$HOME/.termux/termux.properties"; then
  printf "\nextra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]\n" >> "$HOME/.termux/termux.properties"
fi

say "8/9 配置 Starship 提示符和 zsh"
mkdir -p "$HOME/.config"
backup_file "$HOME/.config/starship.toml"
cat > "$HOME/.config/starship.toml" <<'EOF'
format = """
$directory$git_branch$git_status$cmd_duration
$character"""

add_newline = true

[character]
success_symbol = "[❯](bold green)"
error_symbol = "[❯](bold red)"

[directory]
style = "bold cyan"
truncation_length = 3
truncate_to_repo = true

[git_branch]
symbol = "git:"
style = "bold purple"
format = " [$symbol$branch]($style)"

[git_status]
style = "bold yellow"
format = "([$all_status$ahead_behind]($style) )"

[cmd_duration]
min_time = 500
format = " 用时 [$duration](bold yellow)"
EOF

backup_file "$HOME/.zshrc"
cat > "$HOME/.zshrc" <<'EOF'
# ~/.zshrc —— 由 termux-beautify 脚本生成
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE=10000
export SAVEHIST=10000
setopt HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE SHARE_HISTORY INTERACTIVE_COMMENTS
setopt AUTO_CD AUTO_PUSHD EXTENDED_HISTORY

# Oh My Zsh（提示符交给 Starship，所以主题留空）
if [ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]; then
  export ZSH="$HOME/.oh-my-zsh"
  ZSH_THEME=""
  DISABLE_AUTO_UPDATE="true"
  plugins=(git z sudo extract colored-man-pages)
  source "$ZSH/oh-my-zsh.sh"
else
  autoload -Uz compinit && compinit -C
fi

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# 语法高亮要在自动建议之前加载
[ -f "$PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ] && source "$PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
[ -f "$PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ] && source "$PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086'

# Starship 提示符
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# 更好用的命令（有 Nerd Font 时显示图标）
if command -v eza >/dev/null 2>&1; then
  if [ -f "$HOME/.termux/font.ttf" ]; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -la --icons --git --group-directories-first'
    alias la='eza -a --icons --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
  else
    alias ls='eza --group-directories-first'
    alias ll='eza -la --group-directories-first --git'
    alias la='eza -a --group-directories-first'
    alias lt='eza --tree --level=2'
  fi
fi
if command -v bat >/dev/null 2>&1; then
  alias cat='bat --paging=never --style=plain'
  alias catn='bat --paging=never'
fi
command -v fastfetch >/dev/null 2>&1 && alias ff='fastfetch'
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
if command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh) 2>/dev/null || true
fi
EOF

say "9/9 应用设置并切换默认 shell"
command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings >/dev/null 2>&1 || true
if [ "$(basename "${SHELL:-}")" != "zsh" ]; then
  chsh -s zsh >/dev/null 2>&1 || chsh -s "$PREFIX/bin/zsh" >/dev/null 2>&1 || warn "默认 shell 没切换成功，可手动执行：chsh -s zsh"
fi

echo
echo "全部完成！把 Termux 从后台完全划掉再重开，就会看到新配色、新字体和 zsh 提示符。"
echo "原配置已备份到：$BACKUP"
echo "想换主题色：编辑 ~/.termux/colors.properties 后运行 termux-reload-settings"
