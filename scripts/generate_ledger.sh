#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 1 ]]; then echo "Usage: $0 <directory-containing-csv-files>" >&2; exit 1; fi
target_dir=$1
maintainer_id=241008542
high_value_limit=600
[[ -d "$target_dir" ]] || { echo "Error: directory not found: $target_dir" >&2; exit 1; }
shopt -s nullglob
csv_files=("$target_dir"/*.csv)
if (( ${#csv_files[@]} == 0 )); then echo "Error: no CSV files found in $target_dir" >&2; exit 1; fi
declare -A cat_tx=() cat_approved=() cat_issues=()
total_tx=0 approved_volume=0 total_issues=0 high_value_tx=0
for filepath in "${csv_files[@]}"; do
  while IFS=, read -r tx_id category status amount || [[ -n "${tx_id}${category}${status}${amount}" ]]; do
    [[ -z "${tx_id}${category}${status}${amount}" ]] && continue
    total_tx=$((total_tx + 1))
    cat_tx["$category"]=$((${cat_tx["$category"]:-0} + 1))
    if [[ "$status" == APPROVED ]]; then
      approved_volume=$((approved_volume + amount))
      cat_approved["$category"]=$((${cat_approved["$category"]:-0} + amount))
    elif [[ "$status" == FLAGGED || "$status" == DECLINED ]]; then
      total_issues=$((total_issues + 1))
      cat_issues["$category"]=$((${cat_issues["$category"]:-0} + 1))
    fi
    if (( amount > high_value_limit )); then high_value_tx=$((high_value_tx + 1)); fi
  done < "$filepath"
done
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
for category in "${!cat_tx[@]}"; do
  issues=${cat_issues["$category"]:-0}
  tag=CLEAR
  if (( issues > 0 )); then tag=REVIEW; fi
  printf -- '-%s: %s transactions ($%s approved, %s issues) [%s]
' "$category" "${cat_tx[$category]}" "${cat_approved[$category]:-0}" "$issues" "$tag"
done | sort
