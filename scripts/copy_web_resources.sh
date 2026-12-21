#!/bin/sh
# Copy the AI Connect page into the app bundle without node_modules or test files.
set -eu

SRC="${SRCROOT}/Web"
DST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/Web"

rm -rf "${DST}"
mkdir -p "${DST}"

# Runtime files only. Tests, npm metadata, and node_modules stay out of the .app.
cp "${SRC}/index.html" "${DST}/index.html"
cp "${SRC}/styles.css" "${DST}/styles.css"
mkdir -p "${DST}/src" "${DST}/vendor"
cp "${SRC}/src/"*.js "${DST}/src/"
cp "${SRC}/vendor/aiconnect-elements.js" "${DST}/vendor/aiconnect-elements.js"
