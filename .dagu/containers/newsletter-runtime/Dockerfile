# sectors-newsletter-runtime: the system packages the .dagu/workflows/ jobs need.
#
#   node 22      every script in .github/scripts and the skills
#   chromium     Puppeteer (svg2png.mjs) rasterizes chart SVGs to email-safe PNGs
#   git, jq      checkout and commit; jq builds the Supabase MCP config and hook settings
#
# Claude Code and Storing are not baked in: draft-issue.sh installs the versions pinned
# in .github/scripts/package-lock.json on every run, the same as on GitHub. Built on the
# runners host by deploying `newsletter-runtime` from this repo on the Repositories page.

FROM node:22-bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl git jq tzdata \
        chromium fonts-liberation fonts-dejavu-core fonts-noto-color-emoji \
    && rm -rf /var/lib/apt/lists/*

# Puppeteer uses Debian's Chromium rather than downloading its own on every `npm ci`.
# IS_SANDBOX=1: Claude Code refuses --permission-mode bypassPermissions as root unless it
# is told it is in a sandbox. The run is root because runners' token file is root-readable
# only, and a throwaway container per run is the sandbox.
ENV PUPPETEER_SKIP_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium \
    IS_SANDBOX=1 \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    NPM_CONFIG_FUND=false \
    NPM_CONFIG_AUDIT=false

# Empty on purpose: `runners clone` refuses a non-empty directory that is not a checkout.
WORKDIR /workspace
