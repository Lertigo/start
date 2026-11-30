#!/bin/bash
# Lertigo start (macOS) — stawia środowisko członka zespołu i oddaje ster agentowi.
#
#   curl -fsSL https://raw.githubusercontent.com/Lertigo/start/main/mac.sh | bash
#   ... | bash -s -- --codex     # dodatkowo Codex
#   ... | bash -s -- --wispr     # dodatkowo Wispr Flow (dyktowanie głosem)
#
# Flagi można łączyć: bash -s -- --codex --wispr
#
# Idempotentny: na maszynie, która ma już część narzędzi, dostawia brakujące.
set -e

CODEX=0
WISPR=0
for a in "$@"; do
  case "$a" in
    --codex) CODEX=1 ;;
    --wispr) WISPR=1 ;;
  esac
done

krok() { printf '\n\033[1m== %s\033[0m\n' "$1"; }

krok "Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
# brew bywa poza PATH w świeżej powłoce
command -v brew >/dev/null 2>&1 || eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"

krok "Narzędzia: git, gh, node, bitwarden-cli (+ Fork, Ente Auth, Bitwarden, Obsidian, Telegram, Discord)"
brew install git gh node bitwarden-cli
brew install --cask fork || echo "(Fork nie wszedł — nieblokujące, doinstalujesz później)"
brew install --cask ente-auth || echo "(Ente Auth nie wszedł — nieblokujące, doinstalujesz później)"
brew install --cask bitwarden || echo "(Bitwarden nie wszedł — nieblokujące, doinstalujesz później)"
brew install --cask obsidian || echo "(Obsidian nie wszedł — nieblokujące, doinstalujesz później)"
brew install --cask telegram || echo "(Telegram nie wszedł — nieblokujące, doinstalujesz później)"
brew install --cask discord || echo "(Discord nie wszedł — nieblokujące, doinstalujesz później)"
[ "$CODEX" = 1 ] && brew install codex
[ "$WISPR" = 1 ] && brew install --cask wispr-flow

krok "Claude Code"
if ! command -v claude >/dev/null 2>&1; then
  curl -fsSL https://claude.ai/install.sh | bash
fi
export PATH="$HOME/.local/bin:$PATH"
claude --version

krok "Aplikacja Claude (okno zamiast terminala)"
# Ta sama konfiguracja co CLI (~/.claude), wiec pluginy standardu dzialaja
# tez w zakladce Code. Cask `claude` to aplikacja, `claude-code` to samo CLI.
brew install --cask claude || echo "(Aplikacja Claude nie weszla, nieblokujace: pobierzesz z https://claude.com/download)"

krok "Logowanie do GitHuba"
if ! gh auth status >/dev/null 2>&1; then
  gh auth login --hostname github.com --git-protocol https --web
fi

krok "Dostęp do organizacji Lertigo"
if ! gh api orgs/Lertigo >/dev/null 2>&1; then
  echo "To konto GitHub nie widzi organizacji Lertigo."
  echo "Poproś Michała o zaproszenie (podaj mu swój login: $(gh api user --jq .login)),"
  echo "przyjmij je mailem i uruchom tę komendę jeszcze raz."
  exit 1
fi

krok "Start agenta"
# Promptem jest cały plik. Ścieżki pilnuje test test/start-kontrakt.test.mjs w agents-standard.
PROMPT="$(gh api repos/Lertigo/agents-standard/contents/onboarding-agenta.md --jq .content | base64 -d)"
if [ -z "$PROMPT" ]; then
  echo "Nie udało się pobrać onboarding-agenta.md z Lertigo/agents-standard. Zgłoś to Michałowi."
  exit 1
fi
echo "Otwieram Claude Code. Przy pierwszym starcie zaloguj się w przeglądarce, dalej prowadzi agent."
[ "$CODEX" = 1 ] && PROMPT="$PROMPT

Dodatkowo: user chce też Codexa (binarka już zainstalowana) — wykonaj krok o Codexie bez pytania."
exec claude "$PROMPT"
