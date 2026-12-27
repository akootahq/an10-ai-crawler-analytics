#!/usr/bin/env bash
# Put readme.txt on WordPress.org without a release: trunk and the current
# stable tag get this readme, and nothing else changes. For readme-only edits
# such as "Tested up to" after a new WordPress version. WordPress.org builds the
# listing from the stable tag's readme. A version WordPress.org does not have
# yet goes out with deploy-wporg.sh instead.
#
#   bin/deploy-readme.sh            commit (needs SVN_USERNAME and SVN_PASSWORD)
#   bin/deploy-readme.sh --dry-run  show what would change
set -euo pipefail
cd "$(dirname "$0")/.."

slug=an10-ai-crawler-analytics
url="https://plugins.svn.wordpress.org/$slug"
version=$(sed -n 's/^Stable tag: *//p' readme.txt)
dry_run=false
if [ "${1:-}" = "--dry-run" ]; then
	dry_run=true
fi

if ! svn ls "$url/tags/$version/" >/dev/null 2>&1; then
	echo "WordPress.org has no $version yet. Release it instead." >&2
	exit 1
fi

if ! $dry_run && { [ -z "${SVN_USERNAME:-}" ] || [ -z "${SVN_PASSWORD:-}" ]; }; then
	echo "SVN_USERNAME and SVN_PASSWORD must be set." >&2
	exit 1
fi

root=$(pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

svn checkout -q --depth empty "$url" "$work"
svn update -q --parents "$work/trunk/readme.txt" "$work/tags/$version/readme.txt"
cp "$root/readme.txt" "$work/trunk/readme.txt"
cp "$root/readme.txt" "$work/tags/$version/readme.txt"
cd "$work"

if [ -z "$(svn status)" ]; then
	echo "The readme on WordPress.org is already this one. Nothing to do."
	exit 0
fi
echo "Changes to trunk and tags/$version:"
svn diff

if $dry_run; then
	echo "Dry run: nothing committed."
	exit 0
fi

printf '%s' "$SVN_PASSWORD" | svn commit --non-interactive --no-auth-cache \
	--username "$SVN_USERNAME" --password-from-stdin -m "Update readme for $version"
echo "Updated the readme for $version on WordPress.org."
