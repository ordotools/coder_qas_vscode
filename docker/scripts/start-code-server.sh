#!/bin/bash
set -e

# Check if code-server exists
if ! command -v code-server &> /dev/null; then
	echo "ERROR: code-server not found. It should be installed in the Dockerfile."
	exit 1
fi

# Pre-install required extensions only
code-server --install-extension ms-python.python 2>/dev/null || true

# Install Custom CSS extension for UI hiding
code-server --install-extension be5invis.vscode-custom-css 2>/dev/null || true

# Ensure globalStorage directory exists and seed state.vscdb before code-server starts
mkdir -p ~/.local/share/code-server/User/globalStorage
if [ -f /opt/seed/state.vscdb ]; then
	echo "Seeding state.vscdb from /opt/seed/state.vscdb"
	cp -f /opt/seed/state.vscdb ~/.local/share/code-server/User/globalStorage/state.vscdb
	chmod 644 ~/.local/share/code-server/User/globalStorage/state.vscdb
	ls -lh ~/.local/share/code-server/User/globalStorage/state.vscdb || echo "WARNING: state.vscdb not found after copy"
else
	echo "WARNING: /opt/seed/state.vscdb not found, skipping seed"
fi

# Start code-server with maximum lockdown flags
nohup code-server \
	--auth none \
	--port 13337 \
	--bind-addr 0.0.0.0:13337 \
	--disable-getting-started-override \
	--disable-workspace-trust \
	--disable-telemetry \
	/home/student/assignments \
	> /tmp/code-server.log 2>&1 &

# Wait for it to be ready
sleep 3

# Re-seed state.vscdb after code-server initializes (in case it recreates the directory)
if [ -f /opt/seed/state.vscdb ]; then
	sleep 2
	mkdir -p ~/.local/share/code-server/User/globalStorage
	cp -f /opt/seed/state.vscdb ~/.local/share/code-server/User/globalStorage/state.vscdb
	chmod 644 ~/.local/share/code-server/User/globalStorage/state.vscdb
	echo "Re-seeded state.vscdb after code-server initialization"
	ls -lh ~/.local/share/code-server/User/globalStorage/state.vscdb || echo "WARNING: state.vscdb not found after re-seed"
fi

echo "code-server started, check /tmp/code-server.log for details"
