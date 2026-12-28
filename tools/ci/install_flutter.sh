#!/usr/bin/env bash
# Installe la version de Flutter du projet, depuis son dépôt officiel.
set -euo pipefail
git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" \
  https://github.com/flutter/flutter "$RUNNER_TEMP/flutter"
echo "$RUNNER_TEMP/flutter/bin" >> "$GITHUB_PATH"
"$RUNNER_TEMP/flutter/bin/flutter" --version
