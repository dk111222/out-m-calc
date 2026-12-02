#!/bin/sh
set -e
SRC="${SRCROOT}/../third_party/myscript/recognition-assets"
DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/recognition-assets"
if [ ! -f "$SRC/conf/math2.conf" ]; then
  echo "error: MyScript math assets are missing at $SRC" >&2
  exit 1
fi
rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$SRC/." "$DEST/"
