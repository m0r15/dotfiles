#!/bin/sh
# install.sh — bootstrap для dotfiles через chezmoi
# Использование: ./install.sh <github-username>
set -eu

REPO="${1:?Укажите имя репозитория, например: ./install.sh myuser/dotfiles}"
GITHUB_USER="${REPO%%/*}"

log() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }

# --- 1. Определяем ОС ---
OS="$(uname -s)"
case "$OS" in
Darwin) PLATFORM="macos" ;;
Linux) PLATFORM="linux" ;;
*)
  echo "Неизвестная ОС: $OS" >&2; exit 1
  ;;
esac

# --- 2. Ставим базовые зависимости ---
case "$PLATFORM" in
macos)
  if ! command -v git >/dev/null 2>&1; then
    log "Устанавливаю Command Line Tools (включает git)"
    xcode-select --install
  fi
  if ! command -v brew >/dev/null 2>&1; then
    log "Устанавливаю Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)" # Apple Silicon
  fi
  ;;
linux)
  if command -v apt-get >/dev/null 2>&1; then
    # Astra Linux и другие Debian-подобные
    command -v sudo >/dev/null 2>&1 || {
      echo "Нужен sudo"; exit 1
    }
    sudo apt-get update
    sudo apt-get install -y git curl ca-certificates
  else
    echo "Незнакомый дистрибутив: установите git и curl вручную" >&2
    exit 1
  fi
  ;;
esac

# --- 3. Ставим chezmoi в ~/.local/bin (без sudo) ---
if ! command -v chezmoi >/dev/null 2>&1; then
  log "Устанавливаю chezmoi"
  sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "${HOME}/.local/bin"
  export PATH="$HOME/.local/bin:$PATH"
fi

# --- 4. Разворачиваем конфиги ---
log "Инициализирую репозиторий $GITHUB_USER/dotfiles"
chezmoi init --apply "$GITHUB_USER"

# --- 5. Точка входа из репозитория (опционально) ---
# Если в вашем репо лежит run_once_00-packages.sh или similar — chezmoi
# уже выполнил его при apply (скрипты run_once_ выполняются один раз).

log "Готово. Перезапустите терминал (или exec \$SHELL)."
