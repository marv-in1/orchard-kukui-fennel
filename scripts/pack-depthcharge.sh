#!/usr/bin/env bash
# Pack a built kernel, initramfs and all Kukui DTBs into a Depthcharge FIT image.
# This writes only the requested output FILE, never a block device.
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: pack-depthcharge.sh --boot DIR --root SPEC --output FILE [options]

Required:
  --boot DIR       Directory from build-pmos-kernel.sh (contains boot/)
  --root SPEC      Root filesystem, e.g. UUID=xxxx or /dev/mmcblk0p4
  --output FILE    New FIT image, e.g. ./vmlinuz.kpart

Options:
  --initramfs FILE Explicit initramfs image (otherwise auto-detect one)
  --extra-cmdline TEXT  Additional kernel parameters
  --dry-run        Print the mkdepthcharge command without running it
  -h, --help       Show this help

The command requires mkdepthcharge, mkimage and vbutil_kernel plus the
ChromeOS verified-boot keys expected by your depthcharge-tools installation.
Inspect the resulting image before using depthchargectl or dd on a disk.
EOF
}

boot_arg=
root_spec=
output=
initramfs=
extra_cmdline=
dry_run=0
while (($#)); do
    case $1 in
        --boot) boot_arg=${2:?missing directory}; shift 2 ;;
        --root) root_spec=${2:?missing root specification}; shift 2 ;;
        --output) output=${2:?missing output file}; shift 2 ;;
        --initramfs) initramfs=${2:?missing initramfs}; shift 2 ;;
        --extra-cmdline) extra_cmdline=${2:-}; shift 2 ;;
        --dry-run) dry_run=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done
[[ -n $boot_arg && -n $root_spec && -n $output ]] || { usage >&2; exit 2; }
boot_dir=$boot_arg/boot
[[ -d $boot_dir ]] || { printf 'Missing boot directory: %s\n' "$boot_dir" >&2; exit 1; }
# mkdepthcharge must only create/overwrite a regular image file. In particular,
# never pass a partition, disk, device node or symlink as --output.
if [[ -e $output || -L $output ]]; then
    [[ -f $output && ! -L $output ]] || {
        printf 'Refusing non-regular output path: %s\n' "$output" >&2
        exit 1
    }
fi

kernel=
for candidate in \
    "$boot_dir/vmlinuz" \
    "$boot_dir"/vmlinuz-* \
    "$boot_dir/Image" \
    "$boot_dir"/Image-*
do
    [[ -f $candidate ]] || continue
    kernel=$candidate
    break
done
[[ -n $kernel ]] || { printf 'No kernel image found in %s\n' "$boot_dir" >&2; exit 1; }

if [[ -z $initramfs ]]; then
    mapfile -t initramfs_candidates < <(find "$boot_dir" -maxdepth 1 -type f \
        \( -name 'initramfs-*.img' -o -name 'initramfs-*.img-*' -o -name 'initrd.img*' \) -print | sort)
    ((${#initramfs_candidates[@]} == 1)) || {
        printf 'Expected exactly one initramfs in %s; pass --initramfs FILE (found %s).\n' \
            "$boot_dir" "${#initramfs_candidates[@]}" >&2
        exit 1
    }
    initramfs=${initramfs_candidates[0]}
fi
[[ -f $initramfs ]] || { printf 'Missing initramfs: %s\n' "$initramfs" >&2; exit 1; }

mapfile -t dtbs < <(find "$boot_dir/dtbs" -type f -name 'mt8183-kukui*.dtb' -print 2>/dev/null | sort)
((${#dtbs[@]} > 0)) || { printf 'No mt8183-kukui DTBs found below %s\n' "$boot_dir/dtbs" >&2; exit 1; }

cmdline="console=tty1 root=$root_spec rootwait rw"
if [[ -n $extra_cmdline ]]; then
    cmdline+=" $extra_cmdline"
fi
cmd=(mkdepthcharge -o "$output" --arch arm64 --compress lzma --cmdline "$cmdline" -- "$kernel" "$initramfs" "${dtbs[@]}")

if ((dry_run)); then
    printf '%q ' "${cmd[@]}"
    printf '\n'
    exit 0
fi
command -v mkdepthcharge >/dev/null 2>&1 || {
    printf '%s\n' 'mkdepthcharge is missing; install depthcharge-tools and its vboot dependencies.' >&2
    exit 1
}
"${cmd[@]}"
[[ -f $output && ! -L $output ]] || {
    printf 'Output is not a regular file after mkdepthcharge: %s\n' "$output" >&2
    exit 1
}
printf 'Created %s\n' "$output"
printf '%s\n' 'Verify it with depthchargectl check before writing any ChromeOS kernel partition.'
