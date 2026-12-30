#!/bin/bash
set -e

# Runs before start.sh, in the start command. The panel shows the app as building
# while it does, which depends on this file's name: don't rename it.
#
# Typebot, pinned. Building it needs far more RAM than this app gets, so this
# installs the layers that hold the already built apps from the official Docker
# images baptistearno/typebot-builder and typebot-viewer. They are made on the same
# Debian as the platform's Node runtime.
#
# To update, change the version and the digests below. They are in the images'
# manifests (linux/amd64): every layer after "WORKDIR /app", in order, without the
# empty ones.
TYPEBOT_VERSION=3.21.2
BUILDER_LAYERS="
5f6850ca171608daea829c93334e4a39f2f677669044aad6212ed2b02b19c610
77c73cd3e991c3b449550c0fae165aac97a4abe87bcdc2fe508e8e280e289bbc
290be6829e68e4f57ae9c0348d8a801acba48a85174fcab72b80b25496c122d7
b64fe6647713270d1cb129b4d343d06c7ce2c9063f51a81ae112af841feed42e
8c8dce2a7a530d2b216c6fc32721bc1e4fc9a9c62af0f823ed95ff82ebd299f4
50e94c32cc42fd8b1358a0c9e7cd37716871be4317d2c5c3d4cc2fffe2d7386b
b9df9191ed2e031f14719aa0978c1e9d74cac29795cb8ee51905cd490f6319e4
3490c9766d58f73be4be33035dee65111e36d0c4aa92ade4030962902cdc8ac4
84228d7beaaf709e2accdeba4be750101dd5bd289e65af97b10919efc4c765fc
45d8d3a584adead42f79387ff9dd95c046b44a4bbe35ff94e4690ee5c1069702"
VIEWER_LAYERS="
65a1d947cdd0a640aef8182ddba1297b00063279297dbba3cbed88942932fd79
46b57d2951d25a75366773b46e18e3e5bb6afa97d435957ea3d141b468ce221e
62a738a7e4711b146ef02820ccdc778ed35538b8017c978e15baeece8ed56999
16aba3d13e3068e0ba8f856db1e178eed24fe1fa79bb7b398d8380b88829b8a4
b695d7eb3dce311ca5dfbff12f7b167815917857b2d0fed8a1113e5c276853e7"
# redis:7.2.17-bookworm, the step that builds Redis.
LAYER_REDIS=0ae20e089cfd75777657c9af5c559c7635e5e70814942201ef470844b68dc67f

ROOT=/app/typebot # replaced on an update

# Checked here to stop before the download.
for name in DATABASE NEXTAUTH_URL ADMIN_EMAIL; do
  if [ -z "${!name}" ]; then
    echo "$name is not set; see the template's documentation." >&2
    exit 1
  fi
done

# install_layers <repository> <folder> <digests> [tar arguments]
install_layers() {
  local repository=$1 folder=$2 digests=$3 token digest
  shift 3
  mkdir -p "$folder"
  token=$(curl -fsSL --retry 5 \
    "https://auth.docker.io/token?service=registry.docker.io&scope=repository:$repository:pull" \
    | sed 's/.*"token":"\([^"]*\)".*/\1/')
  for digest in $digests; do
    curl -fsSL --retry 5 -H "Authorization: Bearer $token" -o /tmp/layer.tar.gz \
      "https://registry-1.docker.io/v2/$repository/blobs/sha256:$digest"
    echo "$digest  /tmp/layer.tar.gz" | sha256sum -c --quiet
    # The app runs as root without CAP_DAC_OVERRIDE, so files must be its own.
    tar --no-same-owner -xzf /tmp/layer.tar.gz -C "$folder" "$@"
  done
  rm -f /tmp/layer.tar.gz
}

# The marker is written last, so an interrupted install starts over.
if [ "$(cat "$ROOT/.template-version" 2>/dev/null)" != "$TYPEBOT_VERSION" ]; then
  echo "Installing Typebot $TYPEBOT_VERSION (about 270 MB, first start only)..."
  rm -rf "$ROOT"
  install_layers baptistearno/typebot-builder "$ROOT/builder" "$BUILDER_LAYERS" --strip-components=1
  install_layers baptistearno/typebot-viewer "$ROOT/viewer" "$VIEWER_LAYERS" --strip-components=1
  install_layers library/redis "$ROOT" "$LAYER_REDIS" --strip-components=3 usr/local/bin/redis-server
  echo "$TYPEBOT_VERSION" > "$ROOT/.template-version"
fi
