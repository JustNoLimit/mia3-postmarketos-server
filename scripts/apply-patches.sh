#!/bin/sh
# Apply the kernel DTS patch series to a sm61x5-mainline checkout.
# The patches overlap slightly, so GNU patch with fuzz is required; git apply/am
# rejects patch 0002 after 0001.
# Usage: apply-patches.sh <kernel-dir>
set -eu
KERNEL_DIR=${1:?usage: apply-patches.sh <kernel-dir>}
PATCH_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")/../patches" && pwd)

while IFS= read -r p; do
    [ -n "$p" ] || continue
    echo "patch $p"
    patch -p1 --forward --fuzz=3 -d "$KERNEL_DIR" -i "$PATCH_DIR/$p"
done < "$PATCH_DIR/series"
