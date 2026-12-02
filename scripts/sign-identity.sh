#!/bin/bash
# Prints the code signing identity: "Burrow Self-Signed" when a keychain has it, else "-" (ad-hoc).
# macOS remembers granted permissions (Full Disk Access, Automation, ...) by the signature's
# designated requirement. Ad-hoc pins the code hash, so every update would ask again; one
# certificate for every release keeps them. Never replace it: the next update would ask again.
# CI imports it from the SIGN_P12 secret (mole-update.yml).
# No -v: a self-signed certificate is untrusted and -v would hide it; this still needs the private key.
if security find-identity -p codesigning | grep -q '"Burrow Self-Signed"'; then
    echo "Burrow Self-Signed"
else
    echo -
fi
