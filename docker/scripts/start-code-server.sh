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
echo "code-server started, check /tmp/code-server.log for details"
