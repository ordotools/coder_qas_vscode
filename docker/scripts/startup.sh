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

# =========================================================================
# 4. DEPLOY RESTRICTED BASH CONFIGURATION
# =========================================================================
cat > ~/.bashrc.restricted <<'BASHRC'
# Restricted PATH - only whitelisted commands
export PATH="$HOME/bin"

# Nice prompt
export PS1='\[\033[01;32m\]student\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '

# Welcome
echo ""
echo "📚 Assignments: ~/assignments"
echo "📁 Your work:   ~/workspace"
echo ""

# Aliases
alias ll='ls -la'
alias py='python3'

cd ~/assignments 2>/dev/null || true
BASHRC

# Source it from .bashrc if not already
grep -q "bashrc.restricted" ~/.bashrc 2>/dev/null || echo "source ~/.bashrc.restricted" >> ~/.bashrc

# =========================================================================
# 4.5. SEED CODE-SERVER GLOBAL STORAGE STATE DB
# =========================================================================
# Ensure globalStorage directory exists
/usr/bin/sudo mkdir -p /home/student/.local/share/code-server/User/globalStorage

# Copy seeded state.vscdb if it exists (overwrites any existing state)
if [ -f /home/student/.seed/state.vscdb ]; then
	/usr/bin/sudo cp -f /home/student/.seed/state.vscdb /home/student/.local/share/code-server/User/globalStorage/state.vscdb
	/usr/bin/sudo chown student:student /home/student/.local/share/code-server/User/globalStorage/state.vscdb
fi

# =========================================================================
# 5. VS CODE LOCKDOWN - MACHINE SETTINGS (cannot be overridden by user)
# =========================================================================

# Machine settings directory - highest priority, user cannot override
# Use sudo to ensure we can write even if files are root-owned
/usr/bin/sudo mkdir -p /home/student/.local/share/code-server/Machine
/usr/bin/sudo rm -f /home/student/.local/share/code-server/Machine/settings.json
/usr/bin/sudo tee /home/student/.local/share/code-server/Machine/settings.json > /dev/null <<'SETTINGS'
{
  "workbench.startupEditor": "none",
  "workbench.tips.enabled": false,
  "workbench.welcomePage.walkthroughs.openOnInstall": false,
  "workbench.enableExperiments": false,
  "workbench.settings.enableNaturalLanguageSearch": false,
  "workbench.activityBar.visible": true,
  "workbench.sideBar.location": "left",
  "workbench.statusBar.visible": false,
  "workbench.colorTheme": "Visual Studio Dark",
  "workbench.reduceMotion": "on",
  "workbench.editor.decorations.colors": false,
  
  "breadcrumbs.enabled": false,
  
  "extensions.autoCheckUpdates": false,
  "extensions.autoUpdate": false,
  "extensions.ignoreRecommendations": true,
  "extensions.showRecommendationsOnlyOnDemand": true,
  
  "update.mode": "none",
  "update.showReleaseNotes": false,
  
  "telemetry.telemetryLevel": "off",
  
  "security.workspace.trust.enabled": false,
  
  "chat.commandCenter.enabled": false,
  "chat.editor.enabled": false,
  "chat.enabled": false,
  "chat.agent.enabled": false,
  "chat.agent.codeBlockProgress": false,
  "chat.agent.thinking.collapsedTools": "off",
  "chat.agent.thinking.generateTitles": false,
  "chat.checkpoints.enabled": false,
  "chat.detectParticipant.enabled": false,
  "chat.editing.confirmEditRequestRemoval": false,
  "chat.editing.confirmEditRequestRetry": false,
  "chat.extensionTools.enabled": false,
  "chat.extensionUnification.enabled": false,
  "chat.math.enabled": false,
  "chat.viewSessions.orientation": "stacked",
  "inlineChat.enabled": false,
  "github.copilot.enable": { "*": false },
  "github.copilot.editor.enableAutoCompletions": false,
  "github.copilot.chat.enabled": false,
  "github.copilot-chat.enabled": false,
  "github.copilot.advanced": {},
  
  "debug.console.wordWrap": false,
  "debug.toolBarLocation": "hidden",
  "debug.showInStatusBar": "never",
  
  "testing.openTesting": "neverOpen",
  
  "terminal.integrated.defaultProfile.linux": "bash",
  "terminal.integrated.profiles.linux": {
    "bash": {
      "path": "/bin/bash",
      "args": ["--rcfile", "/home/student/.bashrc.restricted"]
    }
  },
  
  "editor.minimap.enabled": false,
  "editor.renderWhitespace": "none",
  "editor.inlineSuggest.enabled": false,
  "editor.suggest.showAI": false,
  "editor.codeActionsOnSave": {},
  "editor.lightbulb.enabled": "off",
  
  "files.autoSave": "afterDelay",
  "files.autoSaveDelay": 1000,
  
  "python.analysis.autoImportCompletions": true,
  "python.terminal.activateEnvironment": false,
  
  "remote.autoForwardPorts": false,
  "remote.forwardOnOpen": false,
  
  "accounts.experimental.showEntitlements": false,
  "settingsSync.enabled": false
}
SETTINGS

# =========================================================================
# 6. VS CODE LOCKDOWN - PRODUCT.JSON (disables features at app level)
# =========================================================================
# Use sudo to ensure we can write even if files are root-owned
/usr/bin/sudo mkdir -p /home/student/.local/share/code-server
/usr/bin/sudo rm -f /home/student/.local/share/code-server/product.json
/usr/bin/sudo tee /home/student/.local/share/code-server/product.json > /dev/null <<'PRODUCT'
{
  "extensionsGallery": {
    "serviceUrl": "",
    "itemUrl": "",
    "controlUrl": "",
    "recommendationsUrl": ""
  },
  "linkProtectionTrustedDomains": [],
  "enableTelemetry": false,
  "aiConfig": {
    "ariaKey": ""
  },
  "extensionEnabledApiProposals": {},
  "configurationSync.store": {}
}
PRODUCT

# =========================================================================
# 7. CSS INJECTION - HIDE UI ELEMENTS (nuclear option for stubborn UI)
# =========================================================================
# Use sudo to ensure we can write even if files are root-owned
/usr/bin/sudo mkdir -p /home/student/.local/share/code-server/User
/usr/bin/sudo rm -f /home/student/.local/share/code-server/User/custom.css
/usr/bin/sudo tee /home/student/.local/share/code-server/User/custom.css > /dev/null <<'CSS'
/* ============================================
   HIDE ACTIVITY BAR ITEMS WE DON'T WANT
   Keep: Explorer, Search, Source Control
   Hide: Run/Debug, Extensions, Accounts, etc.
   ============================================ */

/* Hide Extensions icon in activity bar */
.activitybar .action-item a[aria-label*="Extensions"],
.activitybar .action-item a[href*="extensions"],
.activitybar [id*="workbench.view.extensions"] {
  display: none !important;
}

/* Hide Run and Debug icon */
.activitybar .action-item a[aria-label*="Run and Debug"],
.activitybar .action-item a[aria-label*="Debug"],
.activitybar [id*="workbench.view.debug"] {
  display: none !important;
}

/* Hide Testing icon */
.activitybar .action-item a[aria-label*="Testing"],
.activitybar [id*="workbench.view.testing"] {
  display: none !important;
}

/* Hide Remote Explorer */
.activitybar .action-item a[aria-label*="Remote Explorer"],
.activitybar [id*="workbench.view.remote"] {
  display: none !important;
}

/* Hide Accounts icon at bottom of activity bar */
.activitybar .actions-container.global-actions .action-item a[aria-label*="Accounts"],
.activitybar .composite-bar-container ~ .global-activity .action-item:has([aria-label*="Account"]) {
  display: none !important;
}

/* Hide Manage/Settings gear menu items we don't want */
.activitybar .actions-container.global-actions .action-item a[aria-label*="Manage"] {
  /* Keep settings gear but we'll hide menu items via other means */
}

/* ============================================
   HIDE COPILOT / AI FEATURES
   ============================================ */

/* Hide any Copilot icons */
.activitybar .action-item a[aria-label*="Copilot"],
.activitybar .action-item a[aria-label*="Chat"],
.activitybar .action-item a[aria-label*="AI"],
[class*="copilot"],
[class*="Copilot"],
[id*="copilot"],
[id*="github.copilot"] {
  display: none !important;
}

/* Hide inline suggestions / ghost text from AI */
.ghost-text-decoration,
.suggest-widget .monaco-list-row[aria-label*="Copilot"] {
  display: none !important;
}

/* Hide Copilot status bar items */
.statusbar-item[id*="copilot"],
.statusbar-item a[aria-label*="Copilot"] {
  display: none !important;
}

/* ============================================
   HIDE SIGN-IN / ACCOUNTS UI
   ============================================ */

/* Hide "Sign in" prompts and banners */
[class*="sign-in"],
[class*="signin"],
.notifications-toasts .notification-toast[aria-label*="sign in"],
.notifications-toasts .notification-toast[aria-label*="Sign in"],
.notification-list-item[aria-label*="Account"],
.notification-list-item[aria-label*="sign in"] {
  display: none !important;
}

/* Hide account banner at top */
.workbench-account-banner,
[class*="account-banner"] {
  display: none !important;
}

/* ============================================
   HIDE EXTENSION-RELATED UI
   ============================================ */

/* Hide "Install Extension" prompts */
.extension-editor .install,
.extensions-list .extension-list-item .install,
.notification-toast[aria-label*="extension"],
.notification-toast[aria-label*="Extension"] {
  display: none !important;
}

/* Hide extension recommendations */
.extension-recommendations {
  display: none !important;
}

/* ============================================
   HIDE AGENTS / REMOTE UI
   ============================================ */

/* Hide any "Agents" panel */
.activitybar .action-item a[aria-label*="Agent"],
[id*="workbench.view.agent"] {
  display: none !important;
}

/* ============================================
   STATUS BAR CLEANUP
   ============================================ */

/* Hide sync status */
.statusbar-item[id*="sync"],
.statusbar-item[id*="settingsSync"] {
  display: none !important;
}

/* Hide remote indicator if not needed */
.statusbar-item[id*="remote"],
.statusbar-item.remote-indicator {
  display: none !important;
}

/* ============================================
   COMMAND PALETTE / MENU CLEANUP
   ============================================ */

/* Note: Command palette items can't easily be hidden via CSS
   They're controlled via when clauses and product.json */

/* Hide "Get Started" welcome */
.workbench-welcome-page,
.getting-started-page {
  display: none !important;
}
CSS

# User settings to load custom CSS
/usr/bin/sudo rm -f /home/student/.local/share/code-server/User/settings.json
/usr/bin/sudo tee /home/student/.local/share/code-server/User/settings.json > /dev/null <<'USERSETTINGS'
{
	"vscode_custom_css.imports": [
	"file:///home/student/.local/share/code-server/User/custom.css"
	],
	"vscode_custom_css.policy": true
}
USERSETTINGS

# =========================================================================
# 8. SET PERMISSIONS - DO THIS LAST AFTER ALL FILES ARE WRITTEN
# =========================================================================
# Set ownership for all VS Code files
/usr/bin/sudo chown -R student:student /home/student/.local/share/code-server

# Machine settings: writable (allows remote settings changes)
/usr/bin/sudo chmod 644 /home/student/.local/share/code-server/Machine/settings.json

# Product.json: read-only (app-level lockdown)
/usr/bin/sudo chmod 444 /home/student/.local/share/code-server/product.json

# Custom CSS: read-only (prevent tampering)
/usr/bin/sudo chmod 444 /home/student/.local/share/code-server/User/custom.css

# User settings: writable (VS Code may need to write to this)
/usr/bin/sudo chmod 644 /home/student/.local/share/code-server/User/settings.json

echo "✓ Environment ready"
