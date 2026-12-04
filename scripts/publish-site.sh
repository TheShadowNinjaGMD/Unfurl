#!/usr/bin/env bash
# Publishes the landing page (site/) to GitHub Pages via the gh-pages branch.
# Usage: scripts/publish-site.sh [remote]   (default remote: origin)
# One-time setup: create the GitHub repo, add it as a remote, push main, then
# in GitHub > Settings > Pages choose "Deploy from a branch" > gh-pages > / (root).
set -euo pipefail

REMOTE="${1:-origin}"
cd "$(git rev-parse --show-toplevel)"

if ! git remote get-url "$REMOTE" >/dev/null 2>&1; then
  echo "No git remote named '$REMOTE'. Add one first, e.g.:" >&2
  echo "  git remote add origin https://github.com/TheShadowNinjaGMD/Unfurl.git" >&2
  exit 1
fi

git add site
git diff --cached --quiet || git commit -m "Update landing page"

# Push only the contents of site/ to the gh-pages branch.
git subtree push --prefix site "$REMOTE" gh-pages
echo "Published. Pages URL: https://theshadowninjagmd.github.io/Unfurl/"
