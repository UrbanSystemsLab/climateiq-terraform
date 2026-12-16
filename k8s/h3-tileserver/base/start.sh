#!/bin/sh
# Serves the release named in releases/current, and reloads tileserver-gl with
# SIGHUP when it names another release.
set -u

tiles="${TILES_DIR:-/tiles}"
entrypoint="${TILESERVER_ENTRYPOINT:-/usr/src/app/docker-entrypoint.sh}"
interval="${RELEASE_POLL_SECONDS:-60}"
config=/tmp/tileserver-config.json

# Sets $release from releases/current.
read_release() {
  release=""
  read -r release 2>/dev/null <"$tiles/releases/current" || [ -n "$release" ]
}

# Writes $config from release $1, with absolute paths, if all its files exist.
render() {
  case "$1" in
    "" | *[!A-Za-z0-9._-]*)
      echo "Bad release name: '$1'" >&2
      return 1
      ;;
  esac
  node -e '
    const fs = require("fs");
    const path = require("path");
    const [src, dst, files] = process.argv.slice(1);
    try {
      const config = JSON.parse(fs.readFileSync(src, "utf8"));
      const options = config.options || {};
      config.options = { ...options, paths: { ...options.paths, pmtiles: files } };
      for (const [id, source] of Object.entries(config.data || {})) {
        if (source.pmtiles && !fs.existsSync(path.join(files, source.pmtiles))) {
          throw new Error(`${id}: ${source.pmtiles} not found`);
        }
      }
      fs.writeFileSync(`${dst}.tmp`, JSON.stringify(config));
      fs.renameSync(`${dst}.tmp`, dst);
    } catch (e) {
      console.error(e.message);
      process.exit(1);
    }
  ' "$tiles/releases/$1-config.json" "$config" "$tiles/files"
}

read_release || release=bootstrap
render "$release" || exit 1
serving=$release
rejected=""
echo "Serving release $serving"

"$entrypoint" -c "$config" -p 8080 &
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null; wait "$pid"; exit $?' TERM INT

while kill -0 "$pid" 2>/dev/null; do
  sleep "$interval" &
  wait $!
  read_release || continue
  case "$release" in "$serving" | "$rejected") continue ;; esac
  if render "$release"; then
    echo "Reloading for release $release"
    kill -HUP "$pid"
    serving=$release
  else
    echo "Still serving $serving; could not load release $release" >&2
    rejected=$release
  fi
done
wait "$pid"
