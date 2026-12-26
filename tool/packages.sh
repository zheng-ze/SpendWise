# shellcheck shell=bash
# Sourced by the hook and CI scripts. Reads tool/packages.txt into `packages` (paths).
_packages_file="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/packages.txt"

packages=()
while read -r path; do
  [[ -z "$path" || "$path" == \#* ]] || packages+=("$path")
done < "$_packages_file"
