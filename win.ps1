# Lertigo start (Windows) — stawia środowisko członka zespołu i oddaje ster agentowi.
#
#   irm https://raw.githubusercontent.com/Lertigo/start/main/win.ps1 | iex
#   $env:LERTIGO_CODEX='1'; irm https://raw.githubusercontent.com/Lertigo/start/main/win.ps1 | iex   # dodatkowo Codex
#   $env:LERTIGO_WISPR='1'; irm https://raw.githubusercontent.com/Lertigo/start/main/win.ps1 | iex   # dodatkowo Wispr Flow
#
# Idempotentny: dostawia tylko brakujące. Uruchamiaj w PowerShellu (prompt "PS C:\...").
$ErrorActionPreference = 'Stop'

function Krok($t) { Write-Host "`n== $t" -ForegroundColor Cyan }

# winget doinstalowuje pakiet albo mówi, że już jest — oba wyniki są OK
function Zainstaluj($id) {
  winget install -e --id $id --accept-source-agreements --accept-package-agreements
  if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) {  # -1978335189 = już zainstalowane
    throw "winget nie dal rady zainstalowac $id (kod $LASTEXITCODE)"
  }
}

Krok "Narzędzia: Git, gh, Node (+ Fork, Ente Auth, Bitwarden z CLI, Obsidian, Telegram, Discord)"
Zainstaluj Git.Git
Zainstaluj GitHub.cli
Zainstaluj OpenJS.NodeJS.LTS
try { Zainstaluj Fork.Fork } catch { Write-Host "(Fork nie wszedł — nieblokujące)" }
try { Zainstaluj ente-io.auth-desktop } catch { Write-Host "(Ente Auth nie wszedł — nieblokujące)" }
try { Zainstaluj Bitwarden.Bitwarden } catch { Write-Host "(Bitwarden nie wszedł — nieblokujące)" }
try { Zainstaluj Bitwarden.CLI } catch { Write-Host "(Bitwarden CLI nie wszedł — nieblokujące)" }
try { Zainstaluj Obsidian.Obsidian } catch { Write-Host "(Obsidian nie wszedł — nieblokujące)" }
try { Zainstaluj Telegram.TelegramDesktop } catch { Write-Host "(Telegram nie wszedł — nieblokujące)" }
try { Zainstaluj Discord.Discord } catch { Write-Host "(Discord nie wszedł — nieblokujące)" }
# Codex przez winget, nie npm: npm leży za odświeżeniem PATH niżej, więc na
# świeżej maszynie `npm i -g` tu jeszcze nie istnieje (pakiet sprawdzony 25.08.2026)
if ($env:LERTIGO_CODEX -eq '1') { Zainstaluj OpenAI.Codex }

# Wispr Flow (dyktowanie głosem) nie ma pakietu w katalogu winget-pkgs
# (sprawdzone 20.08.2026), więc na Windowsie zostaje pobranie ze strony.
if ($env:LERTIGO_WISPR -eq '1') {
  Write-Host "Wispr Flow: pobierz z https://wisprflow.ai/get-started (winget nie ma tego pakietu)" -ForegroundColor Yellow
}

Krok "Claude Code"
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  irm https://claude.ai/install.ps1 | iex
}

# Pułapka Windows: świeżo zainstalowane binarki nie są widoczne w tej sesji,
# dopóki nie przeładujemy PATH z rejestru.
Krok "Odświeżenie PATH"
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path','User')
claude --version

Krok "Aplikacja Claude (okno zamiast terminala)"
# Ta sama konfiguracja co CLI (~\.claude), wiec pluginy standardu dzialaja
# tez w zakladce Code. Anthropic.Claude to aplikacja, Anthropic.ClaudeCode to CLI.
try { Zainstaluj Anthropic.Claude } catch { Write-Host "(Aplikacja Claude nie weszla, nieblokujace: pobierzesz z https://claude.com/download)" }

Krok "Logowanie do GitHuba"
gh auth status 2>$null
if ($LASTEXITCODE -ne 0) { gh auth login --hostname github.com --git-protocol https --web }

Krok "Dostęp do organizacji Lertigo"
gh api orgs/Lertigo 1>$null 2>$null
if ($LASTEXITCODE -ne 0) {
  $login = gh api user --jq .login
  Write-Host "To konto GitHub nie widzi organizacji Lertigo."
  Write-Host "Poproś Michała o zaproszenie (podaj mu login: $login),"
  Write-Host "przyjmij je mailem i uruchom tę komendę jeszcze raz."
  exit 1
}

Krok "Start agenta"
# Promptem jest cały plik. Ścieżki pilnuje test test/start-kontrakt.test.mjs w agents-standard.
$b64 = (gh api repos/Lertigo/agents-standard/contents/onboarding-agenta.md --jq .content) -replace "`n",''
$md  = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64))
$prompt = $md.Trim()
if (-not $prompt) {
  throw "Nie udało się pobrać onboarding-agenta.md z Lertigo/agents-standard. Zgłoś to Michałowi."
}
if ($env:LERTIGO_CODEX -eq '1') {
  $prompt += "`n`nDodatkowo: user chce też Codexa (binarka już zainstalowana) — wykonaj krok o Codexie bez pytania."
}
Write-Host "Otwieram Claude Code. Przy pierwszym starcie zaloguj się w przeglądarce, dalej prowadzi agent."
claude $prompt
