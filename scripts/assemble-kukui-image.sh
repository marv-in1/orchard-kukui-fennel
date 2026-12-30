#!/usr/bin/env bash
# Assemble an 8 GiB Kukui USB image without root or loop mounts.
# Required environment:
#   KUKUI_ROOTFS       prepared Arch Linux ARM root directory
#   KUKUI_KPART        signed Depthcharge image (KernelA and KernelB)
#   KUKUI_LEGACY_EXT2  ext2 legacy-boot filesystem
#   KUKUI_OUTPUT       output .img path
set -euo pipefail
# The desktop session injects library paths for its own GUI helpers; they
# must not leak into the image-building host tools.
export LD_LIBRARY_PATH=
unset LD_PRELOAD

: "${KUKUI_ROOTFS:?set KUKUI_ROOTFS}"
: "${KUKUI_KPART:?set KUKUI_KPART}"
: "${KUKUI_LEGACY_EXT2:?set KUKUI_LEGACY_EXT2}"
: "${KUKUI_OUTPUT:?set KUKUI_OUTPUT}"

for file in "$KUKUI_ROOTFS" "$KUKUI_KPART" "$KUKUI_LEGACY_EXT2"; do
    [[ -e $file ]] || { printf 'Missing: %s\n' "$file" >&2; exit 1; }
done
[[ -d $KUKUI_ROOTFS && -f $KUKUI_KPART && -f $KUKUI_LEGACY_EXT2 ]] || {
    printf '%s\n' 'Invalid input types.' >&2; exit 1;
}
[[ ! -e $KUKUI_OUTPUT ]] || { printf 'Refusing to overwrite %s\n' "$KUKUI_OUTPUT" >&2; exit 1; }
[[ ! -e $KUKUI_ROOTFS/host-rootfs && ! -e $KUKUI_ROOTFS/tmp/kukui-tools ]] || {
    printf '%s\n' 'Remove proot bind artifacts from the rootfs first.' >&2; exit 1;
}

sector=512
total_sectors=16777216                 # 8 GiB
root_start=1581056
root_sectors=$((total_sectors - root_start - 33))
# sfdisk keeps an explicit partition size, but rounds an open-ended last
# partition down.  Align the filesystem/partition size to 4 KiB sectors so
# the ext4 superblock never extends past the partition.
root_fs_sectors=$((root_sectors - root_sectors % 8))
kpart_bytes=$(stat -c %s "$KUKUI_KPART")
legacy_bytes=$(stat -c %s "$KUKUI_LEGACY_EXT2")
(( kpart_bytes <= 262144 * sector )) || { printf '%s\n' 'Depthcharge image exceeds a kernel partition.' >&2; exit 1; }
(( legacy_bytes <= 1048576 * sector )) || { printf '%s\n' 'Legacy filesystem exceeds its partition.' >&2; exit 1; }

work=${KUKUI_OUTPUT}.work
rm -rf "$work"
mkdir -p "$work"
root_image=$work/root.ext4
truncate -s $((root_fs_sectors * sector)) "$root_image"
# fakeroot makes mke2fs see root-owned files without changing host ownership.
# Keep the existing Arch Linux ARM alarm user's home writable by UID/GID 1000.
if [[ -d $KUKUI_ROOTFS/home/alarm ]]; then
    env -u LD_PRELOAD LD_LIBRARY_PATH= fakeroot bash -c '
        home=$1; shift
        chown -R 1000:1000 "$home"
        mke2fs -F -q -t ext4 -L rootpart -d "$1" -E root_owner=0:0 "$2"
    ' bash "$KUKUI_ROOTFS/home/alarm" "$KUKUI_ROOTFS" "$root_image"
else
    env -u LD_PRELOAD LD_LIBRARY_PATH= fakeroot mke2fs -F -q -t ext4 -L rootpart \
        -d "$KUKUI_ROOTFS" -E root_owner=0:0 "$root_image"
fi
root_bytes=$(stat -c %s "$root_image")
(( root_bytes <= root_sectors * sector )) || { printf '%s\n' 'Root filesystem is too large.' >&2; exit 1; }

truncate -s $((total_sectors * sector)) "$KUKUI_OUTPUT"
cat > "$work/layout.sfdisk" <<EOF
label: gpt
label-id: 8014920B-EBF2-644A-847D-8E9AC4604029
unit: sectors
start=8192, size=262144, type=FE3A2A5D-4F32-41A7-B725-ACCC3285A309, uuid=45E22D1A-C6C7-BF44-ACF9-5DD730862720, name=KernelA, attrs="GUID:49,51,53,56"
start=270336, size=262144, type=FE3A2A5D-4F32-41A7-B725-ACCC3285A309, uuid=11BBB329-9DC9-DC45-B29D-51D1A9BB853B, name=KernelB, attrs="GUID:48,49,50,51,52"
start=532480, size=1048576, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4, uuid=2FCDBCE7-3828-4518-A399-9CF5C12342F9, attrs="LegacyBIOSBootable"
start=1581056, size=$root_fs_sectors, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4, uuid=94CC72F9-F583-4146-B033-54FDA2DECD89
EOF
sfdisk --no-reread --no-tell-kernel "$KUKUI_OUTPUT" < "$work/layout.sfdisk"
dd if="$KUKUI_KPART" of="$KUKUI_OUTPUT" bs=$sector seek=8192 conv=notrunc status=none
dd if="$KUKUI_KPART" of="$KUKUI_OUTPUT" bs=$sector seek=270336 conv=notrunc status=none
dd if="$KUKUI_LEGACY_EXT2" of="$KUKUI_OUTPUT" bs=$sector seek=532480 conv=notrunc status=none
dd if="$root_image" of="$KUKUI_OUTPUT" bs=$sector seek=$root_start conv=notrunc status=none

printf 'Created %s (%s bytes)\n' "$KUKUI_OUTPUT" "$(stat -c %s "$KUKUI_OUTPUT")"
printf 'Root filesystem: %s bytes; Depthcharge: %s bytes\n' "$root_bytes" "$kpart_bytes"
