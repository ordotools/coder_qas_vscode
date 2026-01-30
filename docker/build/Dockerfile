FROM codercom/enterprise-base:ubuntu

USER root

# Install iptables for network restrictions and code-server
RUN apt-get update && apt-get install -y iptables curl jq && rm -rf /var/lib/apt/lists/*

# Install code-server
RUN curl -fsSL https://code-server.dev/install.sh | sh

# Remove existing coder user (has UID 1000) and create student user
RUN userdel -r coder 2>/dev/null || true \
    && groupdel coder 2>/dev/null || true \
    && useradd --create-home --shell /bin/bash --uid 1000 --user-group student \
    && echo "student ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/student \
    && chmod 0440 /etc/sudoers.d/student

# Create directories student will need
RUN mkdir -p /home/student/assignments /home/student/workspace /home/student/bin \
    && chown -R student:student /home/student

# Ensure code-server directories exist (files will be created by startup.sh)
RUN mkdir -p /home/student/.local/share/code-server/Machine \
    /home/student/.local/share/code-server/User \
    && chown -R student:student /home/student/.local \
    && chmod -R 755 /home/student/.local/share/code-server

# =========================================================================
# SYSTEM-LEVEL CODE-SERVER LOCKDOWN
# Patch code-server's product.json to disable extensions marketplace globally
# =========================================================================
RUN PRODUCT_JSON=$(find /usr/lib/code-server -name "product.json" 2>/dev/null | head -1) && \
    if [ -n "$PRODUCT_JSON" ]; then \
        jq '. + { \
            "extensionsGallery": {"serviceUrl": "", "itemUrl": "", "controlUrl": "", "recommendationsUrl": ""}, \
            "linkProtectionTrustedDomains": [], \
            "enableTelemetry": false, \
            "aiConfig": {"ariaKey": ""}, \
            "sendASmile": {"reportIssueUrl": "", "requestFeatureUrl": ""}, \
            "documentationUrl": "", \
            "releaseNotesUrl": "", \
            "introductoryVideosUrl": "", \
            "tipsAndTricksUrl": "", \
            "newsletterSignupUrl": "" \
        }' "$PRODUCT_JSON" > /tmp/product.json && mv /tmp/product.json "$PRODUCT_JSON"; \
    fi

# Pre-install extensions as student (so they're ready on first boot)
USER student

# Install only the extensions we want
RUN code-server --install-extension ms-python.python || true

USER root

# Create network lockdown script (run at container start)
COPY lockdown-network.sh /usr/local/bin/lockdown-network.sh
RUN chmod +x /usr/local/bin/lockdown-network.sh

# Copy state.vscdb seed file for code-server global storage
# Place in /opt/seed to avoid being overwritten by /home/student volume mount
RUN mkdir -p /opt/seed
COPY files/state.vscdb /opt/seed/state.vscdb
RUN chown student:student /opt/seed/state.vscdb && \
    chmod 644 /opt/seed/state.vscdb && \
    ls -lh /opt/seed/state.vscdb && \
    test -f /opt/seed/state.vscdb || (echo "ERROR: state.vscdb not found after COPY" && exit 1)

# Switch to student user
USER student
WORKDIR /home/student
