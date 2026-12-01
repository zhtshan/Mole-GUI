#!/bin/bash
# Prints the release notes for Burrow <version>: the Chinese "### 更新日志" section of Mole's
# release V<version>, or a link to that release when it has none.
# Usage: scripts/mole-notes.sh 1.75.0
set -euo pipefail

VERSION="$1"
curl -fsSL "https://api.github.com/repos/tw93/Mole/releases/tags/V$VERSION" | python3 -c '
import json, re, sys
version = sys.argv[1]
body = json.load(sys.stdin).get("body") or ""
m = re.search(r"^### 更新日志\s*\n(.*?)(?=^### |\Z)", body, re.M | re.S)
print(f"内置 Mole 更新到 {version}。\n")
if m:
    print("### 更新日志\n\n" + m.group(1).strip())
else:
    print(f"更新内容见 https://github.com/tw93/Mole/releases/tag/V{version}")
' "$VERSION"
