#!/usr/bin/env bash
set -euo pipefail
umask 077
cd -- "$(dirname -- "$0")"
file=$(mktemp ./AN515-57_Driver_Report_XXXXXXXX.txt)
echo "Report: $PWD/${file#./}"
bash ./AN515-57_Install_Drivers.sh --check 2>&1 | tee "$file"
