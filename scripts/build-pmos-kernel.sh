#!/usr/bin/env bash
# Build the pinned pmOS MT8183 kernel without using Alpine as the target OS.
# The resulting tree can be installed into an Arch Linux ARM /boot directory.
set -euo pipefail

here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=kukui-common.sh
source "$here/kukui-common.sh"

usage() {
    cat <<'EOF'
Usage: build-pmos-kernel.sh --pmaports DIR --output DIR [options]

Build Linux 6.6.36 with the pmOS MT8183 patches and kernel config.

Required:
  --pmaports DIR   Checkout of postmarketOS/pmaports containing
                   device/community/linux-postmarketos-mediatek-mt8183
  --output DIR     Destination for boot/, modules and kernel.release

Options:
  -j, --jobs N     Parallel make jobs (default: nproc)
  --cross-prefix P Cross compiler prefix, e.g. aarch64-linux-gnu-
  --dry-run        Print the pinned inputs and exit without building
  --check-inputs   Verify pmOS files and kernel tarball, then exit before compiling
  -h, --help       Show this help

The script does not install anything into /boot and does not write a
Depthcharge partition. Run it on aarch64 or supply a cross compiler prefix.
EOF
}

pmaports=
output=
jobs=$(getconf _NPROCESSORS_ONLN 2>/dev/null || printf '1')
cross_prefix=${CROSS_COMPILE:-}
dry_run=0
check_only=0
while (($#)); do
    case $1 in
        --pmaports) pmaports=${2:?missing directory}; shift 2 ;;
        --output) output=${2:?missing directory}; shift 2 ;;
        -j|--jobs) jobs=${2:?missing job count}; shift 2 ;;
        --cross-prefix) cross_prefix=${2:?missing prefix}; shift 2 ;;
        --dry-run) dry_run=1; shift ;;
        --check-inputs) check_only=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ -n $pmaports && -n $output ]] || { usage >&2; exit 2; }
package_dir=$pmaports/device/community/linux-postmarketos-mediatek-mt8183
if ((dry_run)); then
    printf 'pmOS package: %s\n' "$package_dir"
    printf 'kernel: %s\n' "$KUKUI_KERNEL_VERSION"
    printf 'pmOS reference commit: %s\n' "$KUKUI_PMOS_COMMIT"
    printf 'output: %s\n' "$output"
    printf 'cross prefix: %s\n' "${cross_prefix:-<native aarch64>}"
    exit 0
fi

[[ -f $package_dir/APKBUILD ]] || kukui_die "pmOS kernel APKBUILD not found: $package_dir/APKBUILD"
if [[ -e $pmaports/.git ]]; then
    if command -v git >/dev/null 2>&1; then
        actual_pmos_commit=$(git -C "$pmaports" rev-parse HEAD)
        [[ $actual_pmos_commit == "$KUKUI_PMOS_COMMIT" ]] || \
            kukui_die "pmOS checkout is $actual_pmos_commit; expected $KUKUI_PMOS_COMMIT"
    else
        printf '%s\n' 'pmOS Git metadata exists but git is unavailable; only file hashes will be checked.'
    fi
else
    printf '%s\n' 'pmOS Git metadata not present; pinned file hashes will be checked.'
fi
[[ $jobs =~ ^[1-9][0-9]*$ ]] || kukui_die "jobs must be a positive integer"
for command_name in curl tar xz make patch sha512sum install; do
    command -v "$command_name" >/dev/null 2>&1 || kukui_die "missing build tool: $command_name"
done
if ((check_only == 0)) && [[ $(uname -m) != aarch64 && $(uname -m) != arm64 && -z $cross_prefix ]]; then
    kukui_die "not aarch64; pass --cross-prefix aarch64-linux-gnu-"
fi

pkgver=$(sed -n 's/^pkgver=\([0-9][0-9.]*\).*/\1/p' "$package_dir/APKBUILD" | head -n1)
[[ $pkgver == "$KUKUI_KERNEL_VERSION" ]] || \
    kukui_die "pmOS APKBUILD has pkgver=$pkgver; this script is pinned to $KUKUI_KERNEL_VERSION"

kernel_sha512=7dc497868b5b134eb2aa06e3e33aaae3c8026701ebea5b2183a35c0396576eda20f1d5af2d8468086fe0f9cf6691f2e3f3b3d6d03c5546bf734a8559cde5eabe
kernel_tar=linux-$KUKUI_KERNEL_VERSION.tar.xz
kernel_url=https://cdn.kernel.org/pub/linux/kernel/v6.x/$kernel_tar
patches=(
    arm64-dts-mediatek-mt8183-Add-missing-GPU-clocks.patch
    arm64-dts-mediatek-mt8183-Add-video-encoder-decoder.patch
    arm64-dts-mediatek-mt8183-Drop-VDEC_SYS-register.patch
    arm64-dts-mediatek-mt8183-Add-register-names-and-sys.patch
    arm64-dts-mt8183-Add-jacuzzi-makomo-board.patch
    arm64-dts-mt8183-Add-jacuzzi-pico-pico6-board.patch
    arm64-dts-mt8183-Add-kukui-katsu-board.patch
    arm64-dts-mt8183-Add-kukui-jacuzzi-cerise-board.patch
    mt8183-kukui-jacuzzi-fix-display-resume.patch
    mt8183-kukui-jacuzzi-hack-dpms-resume.patch
    mt8183-fix-bluetooth.patch
    Revert-ASoC-mediatek-mt8183-da7219-max98357-Map-miss.patch
    mt8183-kukui-jacuzzi-fennel14-rt1015p-sound.patch
)
config_name=config-postmarketos-mediatek-mt8183.aarch64
declare -A input_sha512=(
    ["arm64-dts-mediatek-mt8183-Add-missing-GPU-clocks.patch"]=669a1bbf8707ec9294da83336673fbb55061a2eed0c6ddb2613da3ae4fa9b0e2bdbdd91ad166694173e3540ea934b2f3bf27d5f9659a6952de806765eed9b824
    ["arm64-dts-mediatek-mt8183-Add-video-encoder-decoder.patch"]=40246a8da036dc6c21592efd6625a4be22d6f524b067854f17f5671f5f3b134ed1c63a8c03a15a55e9b45b7d8d1a9b63833b86f38a6f5863e02cc8ddbf70fa57
    ["arm64-dts-mediatek-mt8183-Drop-VDEC_SYS-register.patch"]=aee85972804ab4a254f007805e25d30a82bb87e48144a05805ccefd49f8530f588e2c50b6550f302895a675003ffbe8e7986c2214d76763474b88804fe7f1519
    ["arm64-dts-mediatek-mt8183-Add-register-names-and-sys.patch"]=567b13d7508fdf584a64bf3f9d71ba34c045c6e4610ef7f7024ed98f4e7ebbd78c0ee2d5dccc7a50e651e4a088c0621f5150d477520069965466d5db265160ab
    ["arm64-dts-mt8183-Add-jacuzzi-makomo-board.patch"]=c0ac0f26bb515a68b89515a19113a14e2cd11c940f01649a2e4e9261f852be66af6a53683fc3d4f2ae7b1289fa9247111772f458ff96e51742b2b1efc7a73a11
    ["arm64-dts-mt8183-Add-jacuzzi-pico-pico6-board.patch"]=5a1bdadc6cb12c1fb52c1ed8710e0d0c05e91b4559725fe7b26c41bc6fa375800cbb51e554401cdf419fbfdf6ab7f91f1efb5ad333db2e0e0466036f41eff519
    ["arm64-dts-mt8183-Add-kukui-katsu-board.patch"]=69f26a25a9a35eaf8f0c655e3f50a5ab19a5f727b1cdf49ad0c9cb89c69cd9517bd381a62e5197c1f00a7c2f03cd2411415f455e9fb5a2c8c1afa777e754398e
    ["arm64-dts-mt8183-Add-kukui-jacuzzi-cerise-board.patch"]=a95ce4a71d249ef401ca04cf8faf85b9022114d35fef5a0ce18929f734a0ac80ed0332648cc9768625f3c26b3720679e1a20bf8ac564087bd4c64f49cd96cc45
    ["mt8183-kukui-jacuzzi-fix-display-resume.patch"]=519b6468bca78d0e315c826592ae40dddca9daeba7c2b451a20ca996494cca45721833b9138fefbb543f53e0b9257c78ec4fec54de2a160aa8df730daf3ac996
    ["mt8183-kukui-jacuzzi-hack-dpms-resume.patch"]=e9a128a8ddd98c6c8957ba45186afa2ea8ebeac83d4f2db3ff9ee8a5dd8027af90868c334a7b456bfe7dce793517f27ad63efa220bc933e3407f6362da6d7b2a
    ["mt8183-fix-bluetooth.patch"]=d74da1231181835bec82015da1b3f5b08a1fe9c3c35dd712e285891094d94d9427ceac75d32f74be3a635e17d93ad82b37adf97db8176efc91aed17535023fc2
    ["Revert-ASoC-mediatek-mt8183-da7219-max98357-Map-miss.patch"]=9e64ef057ecd9bb23b0b0e830007c50ea9c481f64f460d063e9f64735d70d5a4bcf87d9148aa5cc90963ccd5860fe4a9e6f25556a902332b95ef48537d6ee045
    ["mt8183-kukui-jacuzzi-fennel14-rt1015p-sound.patch"]=9b8707de42635734031495da055c5860addeb656051540f1a14404b10aa8b501168d8b0e274b37bce989db3bc050e9beef722189556f6d782b92cc907731488d
    ["config-postmarketos-mediatek-mt8183.aarch64"]=383aae874341d974231af8cf19e34cb2ec593200c6d4a7e6588bb9e7c0c569c5e0b2ec7ec8f3d7c7a59ce4a946824b5242ac634009adcf3460181113da779f00
)
for file in "${patches[@]}" "$config_name"; do
    [[ -f $package_dir/$file ]] || kukui_die "missing pmOS input: $package_dir/$file"
    actual=$(sha512sum "$package_dir/$file")
    actual=${actual%% *}
    [[ $actual == "${input_sha512[$file]}" ]] || \
        kukui_die "SHA-512 mismatch for pmOS input: $package_dir/$file"
done

mkdir -p "$output"
output=$(CDPATH= cd -- "$output" && pwd)
work_dir=$output/.build-$KUKUI_KERNEL_VERSION
build_dir=$work_dir/linux-$KUKUI_KERNEL_VERSION
if ((check_only == 0)) && [[ -e $build_dir ]]; then
    kukui_die "build directory already exists; choose a new --output: $build_dir"
fi
mkdir -p "$work_dir"
if [[ ! -f $work_dir/$kernel_tar ]]; then
    printf 'Downloading %s\n' "$kernel_url"
    curl -fL --retry 3 "$kernel_url" -o "$work_dir/$kernel_tar"
fi
printf '%s  %s\n' "$kernel_sha512" "$work_dir/$kernel_tar" | sha512sum -c -
if ((check_only)); then
    printf 'Verified %s pinned pmOS input files and the kernel tarball.\n' "$((${#patches[@]} + 1))"
    exit 0
fi
tar -xJf "$work_dir/$kernel_tar" -C "$work_dir"
for patch_file in "${patches[@]}"; do
    printf 'Applying %s\n' "$patch_file"
    patch -d "$build_dir" -p1 -i "$package_dir/$patch_file"
done
cp "$package_dir/$config_name" "$build_dir/.config"

make_args=(ARCH=arm64)
if [[ -n $cross_prefix ]]; then
    make_args+=(CROSS_COMPILE="$cross_prefix")
fi
printf '%s\n' 'Configuring kernel...'
make -C "$build_dir" "${make_args[@]}" olddefconfig
printf '%s\n' 'Building kernel, modules and DTBs...'
make -C "$build_dir" "${make_args[@]}" -j"$jobs"
mkdir -p "$output/boot/dtbs"
make -C "$build_dir" "${make_args[@]}" \
    zinstall modules_install dtbs_install \
    INSTALL_PATH="$output/boot" \
    INSTALL_MOD_PATH="$output" \
    INSTALL_MOD_STRIP=1 \
    INSTALL_DTBS_PATH="$output/boot/dtbs"
kernel_release=$(cat "$build_dir/include/config/kernel.release")
[[ -n $kernel_release ]] || kukui_die 'Kernel release metadata is empty'
[[ -d $output/lib/modules/$kernel_release ]] || \
    kukui_die "installed modules directory does not match kernel release: $kernel_release"
install -D -m 0644 "$build_dir/.config" "$output/boot/config-$kernel_release"
printf '%s\n' "$kernel_release" >"$output/kernel.release"
printf '\nKernel tree written to %s\n' "$output"
printf '%s\n' 'Next: create an initramfs for the Arch root and pack a FIT image with pack-depthcharge.sh.'
