#!/usr/bin/env bash
# Firefox on Linux has no per-user policies, policies.json is system wide
# /etc/firefox/policies is read by distro packages, the snap and the Mozilla tarball/deb

if [ "$(uname)" != "Linux" ]; then
    echo "This script is for Linux only."
    exit 1
fi

# Set working dir
cd "$(dirname "$0")" || exit

# Explicit dir mode: install -D uses root's umask, which may make the dirs unreadable to Firefox
sudo install -d -m 755 /etc/firefox /etc/firefox/policies
sudo install -m 644 policies.json /etc/firefox/policies/policies.json
echo "Installed /etc/firefox/policies/policies.json, restart Firefox and check about:policies"
