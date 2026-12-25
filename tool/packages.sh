# shellcheck shell=bash
# Sourced by the hook and CI scripts. Reads tool/packages.txt into `packages` (paths) and offers
# `package_kind <path>` (dart or flutter) and `pub_get <path>`.
_packages_file="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/packages.txt"

packages=()
while read -r path _; do
  [[ -z "$path" || "$path" == \#* ]] || packages+=("$path")
done < "$_packages_file"

package_kind() {
  awk -v path="$1" '$1 == path { print $2 }' "$_packages_file"
}

pub_get() {
  (cd "$1" && "$(package_kind "$1")" pub get)
}
