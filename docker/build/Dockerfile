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

# Copy configuration files (files are copied into build/ by Terraform)
COPY --chown=student:student files/.bashrc.restricted /home/student/.bashrc.restricted
COPY --chown=student:student files/settings.json /home/student/.local/share/code-server/Machine/settings.json
COPY --chown=student:student files/product.json /home/student/.local/share/code-server/product.json
COPY --chown=student:student files/custom.css /home/student/.local/share/code-server/User/custom.css

# Ensure directories exist and set permissions
RUN mkdir -p /home/student/.local/share/code-server/Machine \
    /home/student/.local/share/code-server/User \
    && chmod 444 /home/student/.local/share/code-server/Machine/settings.json \
    /home/student/.local/share/code-server/product.json \
    && chown -R student:student /home/student/.local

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

# Switch to student user
USER student
WORKDIR /home/student
