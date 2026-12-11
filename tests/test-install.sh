#!/usr/bin/env bash
set -euo pipefail

# Test suite for install.sh
# Tests the installer against its design philosophy:
#   - Idempotent (safe to run multiple times)
#   - Codespaces-first (correct environment detection)
#   - No user interaction (unattended execution)
#   - Cross-platform (graceful skips on macOS)
#
# Uses static analysis + isolated behavioral tests to avoid
# modifying the real environment. Compatible with macOS bash 3.2+.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL_SH="$REPO_ROOT/install.sh"

PASS=0
FAIL=0
ERRORS=()

# ── Helpers ──────────────────────────────────────────────────

pass() {
  PASS=$((PASS + 1))
  echo "  ✓ $1"
}

fail() {
  FAIL=$((FAIL + 1))
  ERRORS+=("$1: $2")
  echo "  ✗ $1"
  echo "    → $2"
}

# ── Tests ────────────────────────────────────────────────────

echo ""
echo "=============================="
echo " install.sh test suite"
echo "=============================="
echo ""

# ── 1. Environment detection ────────────────────────────────

echo "Environment detection"

# Test: Local environment string is exactly "Local"
output=$(CODESPACES="" bash -c "$(grep 'echo.*Environment:' "$INSTALL_SH")" 2>/dev/null)
if [ "$output" = "Environment: Local" ]; then
  pass "Local environment displays 'Local'"
else
  fail "Local environment displays 'Local'" "Got '$output'"
fi

# Test: Codespaces environment string is exactly "Codespaces"
output=$(CODESPACES="true" bash -c "$(grep 'echo.*Environment:' "$INSTALL_SH")" 2>/dev/null)
if [ "$output" = "Environment: Codespaces" ]; then
  pass "Codespaces environment displays 'Codespaces'"
else
  fail "Codespaces environment displays 'Codespaces'" "Got '$output', expected 'Environment: Codespaces'"
fi

echo ""

# ── 2. Installer wiring (static analysis) ───────────────────

echo "Linking behavior tests"

# Test: install.sh links git config when template exists
if grep -q 'link_file "git/.gitconfig" ".gitconfig"' "$INSTALL_SH"; then
  pass "Links git/.gitconfig into home when present"
else
  fail "Links git/.gitconfig into home when present" "Missing git config symlink call"
fi

# Test: install.sh links bash/.bashrc
if grep -q 'link_file "bash/.bashrc" ".bashrc"' "$INSTALL_SH"; then
  pass "Links bash/.bashrc into home"
else
  fail "Links bash/.bashrc into home" "Missing bashrc symlink call"
fi

# Test: bash/.bashrc exists and has safety guards
BASHRC_FILE="$REPO_ROOT/bash/.bashrc"
if [ -f "$BASHRC_FILE" ] && grep -q 'ZSH_VERSION' "$BASHRC_FILE" && grep -q 'command -v zsh' "$BASHRC_FILE"; then
  pass "bash/.bashrc exists with zsh trampoline safety guards"
else
  fail "bash/.bashrc exists with zsh trampoline safety guards" "Missing file or safety guards"
fi

# Test: install.sh links tmux/.tmux.conf
if grep -q 'link_file "tmux/.tmux.conf" ".tmux.conf"' "$INSTALL_SH"; then
  pass "Links tmux/.tmux.conf into home"
else
  fail "Links tmux/.tmux.conf into home" "Missing tmux.conf symlink call"
fi

# Test: install.sh installs zsh-syntax-highlighting
if grep -q 'install_zsh_syntax_highlighting' "$INSTALL_SH"; then
  pass "Calls install_zsh_syntax_highlighting during install"
else
  fail "Calls install_zsh_syntax_highlighting during install" "Missing install_zsh_syntax_highlighting call"
fi

# Test: zsh-syntax-highlighting checks for existing directory (idempotent)
if grep -A5 'install_zsh_syntax_highlighting()' "$INSTALL_SH" | grep -q '\-d.*plugin_dir'; then
  pass "zsh-syntax-highlighting: checks if already installed before cloning"
else
  fail "zsh-syntax-highlighting: checks if already installed" "No directory check found"
fi

# Test: install.sh deploys Claude statusline script via deploy_claude_settings
if grep -q 'statusline-command.sh' "$INSTALL_SH" && grep -q 'deploy_claude_settings' "$INSTALL_SH"; then
  pass "Deploys .claude/statusline-command.sh via deploy_claude_settings"
else
  fail "Deploys .claude/statusline-command.sh via deploy_claude_settings" "Missing statusline deploy in deploy_claude_settings"
fi

# Test: install.sh links the global CLAUDE.md via deploy_claude_settings
# shellcheck disable=SC2016 # Intentional: matching literal $ in source
if [ -f "$REPO_ROOT/.claude/CLAUDE.md" ] && grep -q 'ln -s "$claude_md_src" "$claude_md_dest"' "$INSTALL_SH"; then
  pass "Links .claude/CLAUDE.md via deploy_claude_settings"
else
  fail "Links .claude/CLAUDE.md via deploy_claude_settings" "Missing .claude/CLAUDE.md or its symlink step"
fi

# Test: install.sh merges Claude settings via deploy_claude_settings
if grep -q 'jq -s' "$INSTALL_SH" && grep -q 'deploy_claude_settings' "$INSTALL_SH"; then
  pass "Merges .claude/settings.json via deploy_claude_settings"
else
  fail "Merges .claude/settings.json via deploy_claude_settings" "Missing Claude settings merge in deploy_claude_settings"
fi

# Test: universal skills are deployed for both Claude Code and Codex
# shellcheck disable=SC2016 # Intentional: matching literal ${} in source
if grep -q 'deploy_skills "Claude Code" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"' "$INSTALL_SH"; then
  pass "Deploys universal skills into Claude Code's user skills directory"
else
  fail "Deploys universal skills into Claude Code's user skills directory" "Missing Claude Code deploy_skills call"
fi

# shellcheck disable=SC2016 # Intentional: matching literal ${} in source
if grep -q 'deploy_skills "Codex" "$HOME/.agents/skills"' "$INSTALL_SH"; then
  pass "Deploys universal skills into Codex's user skills directory"
else
  fail "Deploys universal skills into Codex's user skills directory" "Missing Codex deploy_skills call"
fi

# Test: every skill starts with YAML frontmatter so Claude Code and Codex can discover it
invalid_skill_frontmatter=""
while IFS= read -r skill_file; do
  if [ "$(head -n 1 "$skill_file")" != "---" ]; then
    invalid_skill_frontmatter="${invalid_skill_frontmatter}${skill_file#"$REPO_ROOT"/} "
  fi
done < <(find "$REPO_ROOT/.claude/skills" -mindepth 2 -maxdepth 2 -name SKILL.md -print)

if [ -z "$invalid_skill_frontmatter" ]; then
  pass "Every universal skill starts with YAML frontmatter"
else
  fail "Every universal skill starts with YAML frontmatter" "Invalid: $invalid_skill_frontmatter"
fi

# Test: install.sh deploys VS Code settings
if grep -q 'deploy_vscode_settings' "$INSTALL_SH"; then
  pass "Calls deploy_vscode_settings during install"
else
  fail "Calls deploy_vscode_settings during install" "Missing deploy_vscode_settings call in main()"
fi

# Test: install.sh calls install_claude_code in main()
if grep -q 'install_claude_code' "$INSTALL_SH"; then
  pass "Calls install_claude_code during install"
else
  fail "Calls install_claude_code during install" "Missing install_claude_code call in main()"
fi

# Test: install_claude_code is gated to Codespaces only
if grep -q 'CODESPACES' "$INSTALL_SH" && grep -A2 'install_claude_code()' "$INSTALL_SH" | grep -q 'CODESPACES'; then
  pass "install_claude_code is gated to Codespaces environment"
else
  fail "install_claude_code is gated to Codespaces environment" "Missing CODESPACES guard"
fi

# Test: install_claude_code uses the native installer (not npm)
if grep -A20 'install_claude_code()' "$INSTALL_SH" | grep -q 'claude.ai/install.sh'; then
  pass "install_claude_code uses native installer (claude.ai/install.sh)"
else
  fail "install_claude_code uses native installer (claude.ai/install.sh)" "Expected curl to claude.ai/install.sh"
fi

# Test: install_claude_code checks if already installed (idempotent)
if grep -A20 'install_claude_code()' "$INSTALL_SH" | grep -q 'command -v claude'; then
  pass "install_claude_code is idempotent (checks if claude already installed)"
else
  fail "install_claude_code is idempotent (checks if claude already installed)" "Missing command -v claude check"
fi

# ── 3. apt package parsing ──────────────────────────────────

echo "Package file parsing"

# Create a temporary fixture to test parsing logic without coupling to repo contents
FIXTURE_DIR=$(mktemp -d)
trap 'rm -rf "$FIXTURE_DIR"' EXIT
cat > "$FIXTURE_DIR/apt-packages.txt" <<'EOF'
# Core tools
zsh
  ripgrep   

# Commented out
# htop
EOF

# Test: jq is listed (required by claude/statusline-command.sh)
if grep -qx 'jq' "$REPO_ROOT/apt-packages.txt"; then
  pass "apt-packages.txt includes jq (required by Claude statusline)"
else
  fail "apt-packages.txt includes jq" "jq missing from apt-packages.txt"
fi

# Test: Reads packages correctly (skipping comments and blanks)
packages=$(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$FIXTURE_DIR/apt-packages.txt")
expected=$'zsh\nripgrep'
if [ "$packages" = "$expected" ]; then
  pass "Parses package file correctly (strips comments, blanks, whitespace)"
else
  fail "Parses package file correctly" "Got '$packages'"
fi

# Test: Array iteration uses values, not count
# Reproduces the for-loop pattern; uses while-read for macOS bash 3.x compat
# printf adds trailing newline to handle files missing one (POSIX read quirk)
iterated=()
while IFS= read -r pkg; do
  [ -n "$pkg" ] && iterated+=("$pkg")
done < <(sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$FIXTURE_DIR/apt-packages.txt" && printf '\n')

if [ "${#iterated[@]}" -eq 2 ] && [ "${iterated[0]}" = "zsh" ] && [ "${iterated[1]}" = "ripgrep" ]; then
  pass "Array iteration yields package names"
else
  fail "Array iteration yields package names" "Got ${iterated[*]:-nothing}"
fi

# Test: install.sh uses correct array expansion in package loop
# ${apt_packages[@]} iterates values; ${#apt_packages[@]} is the count (bug)
loop_line=$(grep 'for package in' "$INSTALL_SH")
# shellcheck disable=SC2016 # Intentional: matching literal ${} in source
if echo "$loop_line" | grep -q '"\${apt_packages\[@\]}"'; then
  pass "Package loop iterates array values (\${apt_packages[@]})"
elif echo "$loop_line" | grep -q '"\${#apt_packages\[@\]}"'; then
  fail "Package loop iterates array values" "Uses \${#apt_packages[@]} (array length) instead of \${apt_packages[@]}"
else
  fail "Package loop iterates array values" "Unexpected pattern: $loop_line"
fi

echo ""

# ── 4. Graceful skips (cross-platform) ──────────────────────

echo "Cross-platform graceful skips"

# Test: Script checks for apt-get before trying to use it
if grep -q 'command -v apt-get' "$INSTALL_SH"; then
  pass "Checks for apt-get availability before use"
else
  fail "Checks for apt-get availability before use" "No apt-get check found"
fi

# Test: Script checks for package file existence
if grep -q '! -f.*APT_PACKAGES_FILE' "$INSTALL_SH"; then
  pass "Checks apt-packages.txt existence before reading"
else
  fail "Checks apt-packages.txt existence before reading" "No file existence check found"
fi

# Test: Script checks for curl before Oh My Zsh install
if grep -q 'command -v curl' "$INSTALL_SH"; then
  pass "Checks for curl before Oh My Zsh install"
else
  fail "Checks for curl before Oh My Zsh install" "No curl check found"
fi

# Test: Script checks for git before clone operations
git_checks=$(grep -c 'command -v git' "$INSTALL_SH")
if [ "$git_checks" -ge 2 ]; then
  pass "Checks for git before clone operations ($git_checks checks)"
else
  fail "Checks for git before clone operations" "Only $git_checks git checks found, expected ≥2"
fi

echo ""

# ── 5. Symlink behavior (link_file) ─────────────────────────

echo "Symlink behavior (link_file)"

SANDBOX="$(mktemp -d)"
FAKE_HOME="$SANDBOX/home"
FAKE_DOTFILES="$SANDBOX/dotfiles"
mkdir -p "$FAKE_HOME" "$FAKE_DOTFILES/zsh"
echo "zsh config" > "$FAKE_DOTFILES/zsh/.zshrc"

# Extract link_file function and test it in isolation
cat > "$SANDBOX/test_link.sh" << 'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
DOTFILES_DIR="$1"; shift
export HOME="$1"; shift
ACTION="$1"; shift

link_file() {
  local src="$DOTFILES_DIR/$1"
  local dest="$HOME/$2"
  if [ ! -e "$src" ]; then
    echo "ERROR: Source file does not exist: $src" >&2
    return 1
  fi
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    echo "ALREADY_CORRECT"
    return
  fi
  if [ -L "$dest" ] || [ -e "$dest" ]; then
    local backup="$dest.bak"
    if [ -e "$backup" ]; then
      echo "ERROR: Backup already exists: $backup" >&2
      return 1
    fi
    mv "$dest" "$backup"
    echo "BACKED_UP"
  fi
  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  echo "LINKED"
}

case "$ACTION" in
  create)    link_file "zsh/.zshrc" ".zshrc" ;;
  idempotent) link_file "zsh/.zshrc" ".zshrc" ;;
  backup)    echo "original" > "$HOME/.target"; link_file "zsh/.zshrc" ".target" ;;
  backup_exists) echo "original" > "$HOME/.target2"; echo "old" > "$HOME/.target2.bak"; link_file "zsh/.zshrc" ".target2" ;;
  missing)   link_file "nonexistent" ".test" ;;
esac
SCRIPT
chmod +x "$SANDBOX/test_link.sh"

# Test: Creates symlink to correct target
output=$(bash "$SANDBOX/test_link.sh" "$FAKE_DOTFILES" "$FAKE_HOME" create 2>&1)
if [ -L "$FAKE_HOME/.zshrc" ]; then
  target=$(readlink "$FAKE_HOME/.zshrc")
  if [ "$target" = "$FAKE_DOTFILES/zsh/.zshrc" ]; then
    pass "Creates correct symlink (~/.zshrc → zsh/.zshrc)"
  else
    fail "Creates correct symlink" "Points to '$target'"
  fi
else
  fail "Creates correct symlink" "$HOME/.zshrc is not a symlink"
fi

# Test: Idempotent — running again skips
output=$(bash "$SANDBOX/test_link.sh" "$FAKE_DOTFILES" "$FAKE_HOME" idempotent 2>&1)
if echo "$output" | grep -q "ALREADY_CORRECT"; then
  pass "Idempotent: skips when symlink already correct"
else
  fail "Idempotent: skips when symlink already correct" "Got: $output"
fi

# Test: Backs up existing file before replacing
output=$(bash "$SANDBOX/test_link.sh" "$FAKE_DOTFILES" "$FAKE_HOME" backup 2>&1)
if [ -f "$FAKE_HOME/.target.bak" ] && echo "$output" | grep -q "BACKED_UP"; then
  pass "Backs up existing file before symlinking"
else
  fail "Backs up existing file" "No backup created or wrong output: $output"
fi

# Test: Refuses to overwrite existing backup
set +e
output=$(bash "$SANDBOX/test_link.sh" "$FAKE_DOTFILES" "$FAKE_HOME" backup_exists 2>&1)
exit_code=$?
set -e
if [ "$exit_code" -ne 0 ] && echo "$output" | grep -q "Backup already exists"; then
  pass "Refuses to overwrite existing .bak file"
else
  fail "Refuses to overwrite existing .bak file" "exit=$exit_code, output: $output"
fi

# Test: Errors on missing source file
set +e
output=$(bash "$SANDBOX/test_link.sh" "$FAKE_DOTFILES" "$FAKE_HOME" missing 2>&1)
exit_code=$?
set -e
if [ "$exit_code" -ne 0 ] && echo "$output" | grep -q "ERROR.*does not exist"; then
  pass "Errors on missing source file"
else
  fail "Errors on missing source file" "exit=$exit_code, output: $output"
fi

rm -rf "$SANDBOX"

echo ""

# ── 6. Skill deployment behavior ───────────────────────────

echo "Skill deployment behavior"

SKILLS_SANDBOX="$(mktemp -d)"
SKILLS_DOTFILES="$SKILLS_SANDBOX/dotfiles"
CLAUDE_SKILLS="$SKILLS_SANDBOX/home/.claude/skills"
CODEX_SKILLS="$SKILLS_SANDBOX/home/.agents/skills"
mkdir -p "$SKILLS_DOTFILES/.claude/skills/example"
cat > "$SKILLS_DOTFILES/.claude/skills/example/SKILL.md" <<'EOF'
---
name: example
description: Example fixture skill.
---
EOF

# Exercise the installer's real helper without running the full installer.
sed -n '/^deploy_skills()/,/^}/p' "$INSTALL_SH" > "$SKILLS_SANDBOX/deploy_skills.sh"
DOTFILES_DIR="$SKILLS_DOTFILES" bash -c '
  set -euo pipefail
  source "$1"
  deploy_skills "Claude Code" "$2"
  deploy_skills "Codex" "$3"
' _ "$SKILLS_SANDBOX/deploy_skills.sh" "$CLAUDE_SKILLS" "$CODEX_SKILLS"

expected_target="$SKILLS_DOTFILES/.claude/skills/example/"
if [ "$(readlink "$CLAUDE_SKILLS/example")" = "$expected_target" ] && [ "$(readlink "$CODEX_SKILLS/example")" = "$expected_target" ]; then
  pass "Links each universal skill into both Claude Code and Codex"
else
  fail "Links each universal skill into both Claude Code and Codex" "One or both skill symlinks have the wrong target"
fi

output=$(DOTFILES_DIR="$SKILLS_DOTFILES" bash -c '
  set -euo pipefail
  source "$1"
  deploy_skills "Codex" "$2"
' _ "$SKILLS_SANDBOX/deploy_skills.sh" "$CODEX_SKILLS" 2>&1)
if echo "$output" | grep -q 'Codex skill symlink already correct: example'; then
  pass "Skill deployment is idempotent"
else
  fail "Skill deployment is idempotent" "Got: $output"
fi

rm -rf "$SKILLS_SANDBOX"

echo ""

# ── 7. Idempotency guards (static analysis) ─────────────────

echo "Idempotency guards"

# Test: Oh My Zsh checks for existing directory
if grep -q '\-d.*oh-my-zsh' "$INSTALL_SH"; then
  pass "Oh My Zsh: checks if already installed before downloading"
else
  fail "Oh My Zsh: checks if already installed" "No directory check found"
fi

# Test: Powerlevel10k checks for existing directory
if grep -q '\-d.*powerlevel10k' "$INSTALL_SH"; then
  pass "Powerlevel10k: checks if already installed before cloning"
else
  fail "Powerlevel10k: checks if already installed" "No directory check found"
fi

# Test: zsh-autosuggestions checks for existing directory (via $plugin_dir variable)
if grep -q '\-d.*plugin_dir' "$INSTALL_SH"; then
  pass "zsh-autosuggestions: checks if already installed before cloning"
else
  fail "zsh-autosuggestions: checks if already installed" "No directory check found"
fi

# Test: link_file checks for existing correct symlink
if grep -q 'readlink.*dest.*=.*src' "$INSTALL_SH"; then
  pass "link_file: checks if symlink already correct"
else
  fail "link_file: checks if symlink already correct" "No readlink comparison found"
fi

# Test: RUNZSH=no prevents Oh My Zsh from launching interactive shell
if grep -q 'RUNZSH=no' "$INSTALL_SH"; then
  pass "Oh My Zsh: RUNZSH=no prevents interactive shell"
else
  fail "Oh My Zsh: RUNZSH=no prevents interactive shell" "Missing RUNZSH=no"
fi

# Test: KEEP_ZSHRC=yes prevents Oh My Zsh from overwriting .zshrc
if grep -q 'KEEP_ZSHRC=yes' "$INSTALL_SH"; then
  pass "Oh My Zsh: KEEP_ZSHRC=yes preserves existing .zshrc"
else
  fail "Oh My Zsh: KEEP_ZSHRC=yes preserves existing .zshrc" "Missing KEEP_ZSHRC=yes"
fi

echo ""

# ── 8. Script safety ────────────────────────────────────────

echo "Script safety"

# Test: Uses strict mode
if head -3 "$INSTALL_SH" | grep -q 'set -euo pipefail'; then
  pass "Uses strict mode (set -euo pipefail)"
else
  fail "Uses strict mode" "Missing set -euo pipefail in header"
fi

# Test: Errors go to stderr
stderr_count=$(grep -c '>&2' "$INSTALL_SH")
if [ "$stderr_count" -ge 3 ]; then
  pass "Error messages written to stderr ($stderr_count instances)"
else
  fail "Error messages written to stderr" "Only $stderr_count instances found"
fi

# Test: Does not allow insecure apt repositories globally
if grep -q 'Acquire::AllowInsecureRepositories=true' "$INSTALL_SH"; then
  fail "Does not allow insecure apt repositories globally" "Found Acquire::AllowInsecureRepositories=true"
else
  pass "Does not allow insecure apt repositories globally"
fi

# Test: Does not allow downgrade to insecure repositories
if grep -q 'Acquire::AllowDowngradeToInsecureRepositories=true' "$INSTALL_SH"; then
  fail "Does not allow downgrade to insecure repositories" "Found Acquire::AllowDowngradeToInsecureRepositories=true"
else
  pass "Does not allow downgrade to insecure repositories"
fi

# Test: Includes targeted workaround for broken yarn source
if grep -q 'disable_broken_yarn_apt_source' "$INSTALL_SH" && grep -q 'dl.yarnpkg.com' "$INSTALL_SH"; then
  pass "Has targeted yarn apt source recovery logic"
else
  fail "Has targeted yarn apt source recovery logic" "Missing helper function or yarn source detection"
fi

# ── 9. Statusline script behavior ─────────────────────────

echo "Statusline script behavior"

STATUSLINE_SH="$REPO_ROOT/.claude/statusline-command.sh"
# Helper: strip ANSI escape sequences from output
strip_ansi() { sed 's/\x1b\[[0-9;]*m//g'; }

# Test: percentage display at 30%
sl_output=$(echo '{"cwd":"/tmp","model":{"display_name":"Test"},"context_window":{"used_percentage":30}}' | bash "$STATUSLINE_SH" 2>/dev/null)
sl_plain=$(echo "$sl_output" | strip_ansi)
if echo "$sl_plain" | grep -q 'tmp.*│.*Test.*│.*30%'; then
  pass "Statusline: renders dir, model, and percentage"
else
  fail "Statusline: renders dir, model, and percentage" "Got: $sl_plain"
fi

# Test: uses yellow (color 33) for percentage
# Match the raw escape: piping through `cat -v` breaks on macOS, which splits the
# multi-byte "│" into invalid UTF-8 that BSD grep then refuses to match.
if echo "$sl_output" | grep -q $'\033\\[33m30%'; then
  pass "Statusline: uses yellow for context percentage"
else
  fail "Statusline: uses yellow for context percentage" "Expected color 33 in output"
fi

# Test: null used_percentage falls back to 0%
sl_output=$(echo '{"cwd":"/tmp","model":{"display_name":"Test"},"context_window":{"used_percentage":null}}' | bash "$STATUSLINE_SH" 2>/dev/null)
sl_plain=$(echo "$sl_output" | strip_ansi)
if echo "$sl_plain" | grep -q '0%'; then
  pass "Statusline: null percentage renders as 0%"
else
  fail "Statusline: null percentage renders as 0%" "Got: $sl_plain"
fi

# Test: absent context_window falls back to 0%
sl_output=$(echo '{"cwd":"/tmp","model":{"display_name":"Test"}}' | bash "$STATUSLINE_SH" 2>/dev/null)
sl_plain=$(echo "$sl_output" | strip_ansi)
if echo "$sl_plain" | grep -q '0%'; then
  pass "Statusline: absent context_window renders as 0%"
else
  fail "Statusline: absent context_window renders as 0%" "Got: $sl_plain"
fi

# Test: missing cwd falls back gracefully (no "null" in output)
sl_output=$(echo '{"model":{"display_name":"Test"},"context_window":{"used_percentage":5}}' | bash "$STATUSLINE_SH" 2>/dev/null)
sl_plain=$(echo "$sl_output" | strip_ansi)
if echo "$sl_plain" | grep -qv 'null'; then
  pass "Statusline: missing cwd does not render 'null'"
else
  fail "Statusline: missing cwd does not render 'null'" "Got: $sl_plain"
fi

# Test: session name appears when provided
sl_output=$(echo '{"cwd":"/tmp","model":{"display_name":"Test"},"context_window":{"used_percentage":10},"session_name":"my-session"}' | bash "$STATUSLINE_SH" 2>/dev/null)
sl_plain=$(echo "$sl_output" | strip_ansi)
if echo "$sl_plain" | grep -q 'my-session'; then
  pass "Statusline: session name rendered when present"
else
  fail "Statusline: session name rendered when present" "Got: $sl_plain"
fi

echo ""

# ── Results ──────────────────────────────────────────────────

echo "=============================="
echo " Results: $PASS passed, $FAIL failed"
echo "=============================="

if [ ${#ERRORS[@]} -gt 0 ]; then
  echo ""
  echo "Failures:"
  for err in "${ERRORS[@]}"; do
    echo "  ✗ $err"
  done
fi

echo ""
exit "$FAIL"
