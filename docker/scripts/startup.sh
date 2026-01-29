set -e

# =========================================================================
# 1. SETUP RESTRICTED COMMANDS
# =========================================================================
mkdir -p ~/bin

# Whitelist of allowed commands
ALLOWED="cat ls pwd cp mv mkdir rmdir rm head \
	tail less more grep wc echo sort uniq diff \
	touch file clear whoami date python3 pip3 \
	python pip node npm git"

for cmd in $ALLOWED; do
	CMD_PATH=$(which $cmd 2>/dev/null || true)
	if [ -n "$CMD_PATH" ] && [ -x "$CMD_PATH" ]; then
		ln -sf "$CMD_PATH" ~/bin/$cmd 2>/dev/null || true
	fi
done

# =========================================================================
# 2. CLONE/UPDATE ASSIGNMENTS
# =========================================================================
if [ ! -d ~/assignments/.git ]; then
	echo "Cloning assignments..."
	git clone "${ASSIGNMENTS_REPO_URL}" ~/assignments 2>/dev/null || {
		echo "Could not clone repo - creating empty assignments folder"
			mkdir -p ~/assignments
		}
	else
		echo "Updating assignments..."
		cd ~/assignments
		git fetch origin && git reset --hard origin/main 2>/dev/null || true
fi

# =========================================================================
# 3. PROTECT INSTRUCTION FILES (read-only)
# =========================================================================
find ~/assignments -name "README.md" -exec chmod 444 {} \; 2>/dev/null || true
find ~/assignments -name "_*" -exec chmod 444 {} \; 2>/dev/null || true

# Source it from .bashrc if not already
grep -q "bashrc.restricted" ~/.bashrc 2>/dev/null || echo "source ~/.bashrc.restricted" >> ~/.bashrc

# =========================================================================
# 5. VS CODE LOCKDOWN - MACHINE SETTINGS (cannot be overridden by user)
# =========================================================================

# Machine settings directory - highest priority, user cannot override
# Files are deployed via Dockerfile, ensure permissions are correct
mkdir -p ~/.local/share/code-server/Machine
if [ -f ~/.local/share/code-server/Machine/settings.json ]; then
	chmod 444 ~/.local/share/code-server/Machine/settings.json
fi

# =========================================================================
# 6. VS CODE LOCKDOWN - PRODUCT.JSON (disables features at app level)
# =========================================================================
# File is deployed via Dockerfile, ensure permissions are correct
mkdir -p ~/.local/share/code-server
if [ -f ~/.local/share/code-server/product.json ]; then
	chmod 444 ~/.local/share/code-server/product.json
fi

# =========================================================================
# 7. CSS INJECTION - HIDE UI ELEMENTS (nuclear option for stubborn UI)
# =========================================================================
# custom.css is deployed via Dockerfile, just ensure directory exists
mkdir -p ~/.local/share/code-server/User

# User settings to load custom CSS
cat > ~/.local/share/code-server/User/settings.json <<'USERSETTINGS'
{
	"vscode_custom_css.imports": [
	"file:///home/student/.local/share/code-server/User/custom.css"
	],
	"vscode_custom_css.policy": true
}
USERSETTINGS

echo "✓ Environment ready"
