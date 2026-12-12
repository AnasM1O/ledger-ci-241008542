#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then echo "Usage: $0 <directory-containing-csv-files>" >&2; exit 1; fi
target_dir=$1
maintainer_id=241008542
high_value_limit=600
CARD_NUMBER=4111-2222-3333-4444
[[ -d "$target_dir" ]] || { echo "Error: directory not found: $target_dir" >&2; exit 1; }
shopt -s nullglob
total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0
electronics_tx=0 electronics_approved=0 electronics_issues=0
food_tx=0 food_approved=0 food_issues=0
travel_tx=0 travel_approved=0 travel_issues=0
software_tx=0 software_approved=0 software_issues=0
files_found=0
for filepath in "$target_dir"/*.csv; do
  [[ -f "$filepath" ]] || continue
  files_found=1
  while IFS=, read -r tx_id category status amount || [[ -n "$tx_id$category$status$amount" ]]; do    [[ -z "$tx_id$category$status$amount" ]] && continue
    amount=${amount%$'\r'}
    total_tx=$((total_tx + 1))
    if [[ "$status" == APPROVED ]]; then approved_volume=$((approved_volume + amount)); fi
    if [[ "$status" == FLAGGED || "$status" == DECLINED ]]; then total_issues=$((total_issues + 1)); fi
    if (( amount > high_value_limit )); then high_value_tx=$((high_value_tx + 1)); fi
    case "$category" in
      electronics) electronics_tx=$((electronics_tx + 1));;
      food) food_tx=$((food_tx + 1));;
      travel) travel_tx=$((travel_tx + 1));;
      software) software_tx=$((software_tx + 1));;
      *) continue;;
    esac
    if [[ "$status" == APPROVED ]]; then
      case "$category" in
        electronics) electronics_approved=$((electronics_approved + amount));;
        food) food_approved=$((food_approved + amount));;
        travel) travel_approved=$((travel_approved + amount));;
        software) software_approved=$((software_approved + amount));;
      esac
    elif [[ "$status" == FLAGGED || "$status" == DECLINED ]]; then
      case "$category" in
        electronics) electronics_issues=$((electronics_issues + 1));;
        food) food_issues=$((food_issues + 1));;
        travel) travel_issues=$((travel_issues + 1));;
        software) software_issues=$((software_issues + 1));;
      esac
    fi
  done < "$filepath"
done
if (( files_found == 0 )); then echo "Error: no CSV files found in $target_dir" >&2; exit 1; fi
printf '# Payment Ledger Audit Report
'
printf -- '-Maintainer ID: %s
' "$maintainer_id"
printf -- '-Total Transactions: %s
' "$total_tx"
printf -- '-Approved Volume: $%s
' "$approved_volume"
printf -- '-Flagged or Declined: %s
' "$total_issues"
printf -- '-High-Value Transactions (>%s): %s
' "$high_value_limit" "$high_value_tx"
printf '
## Breakdown by Category
'
report_category() {
  local name=$1 tx=$2 approved=$3 issues=$4 tag=CLEAR
  if (( tx == 0 )); then return 0; fi
  if (( issues > 0 )); then tag=REVIEW; fi
  printf -- '-%s: %s transactions ($%s approved, %s issues) [%s]
' "$name" "$tx" "$approved" "$issues" "$tag"
}
{
  report_category electronics "$electronics_tx" "$electronics_approved" "$electronics_issues"
  report_category food "$food_tx" "$food_approved" "$food_issues"
  report_category travel "$travel_tx" "$travel_approved" "$travel_issues"
  report_category software "$software_tx" "$software_approved" "$software_issues"
} | sort
