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
  while IFS=, read -r tx_id category status amount; do
    [[ -z "${tx_id}${category}${status}${amount}" ]] && continue
    ((total_tx+=1))
    ((cat_tx["$category"]+=1))
    if [[ "$status" == APPROVED ]]; then
      ((approved_volume+=amount))
      ((cat_approved["$category"]+=amount))
    elif [[ "$status" == FLAGGED || "$status" == DECLINED ]]; then
      ((total_issues+=1))
      ((cat_issues["$category"]+=1))
    fi
    if (( amount > high_value_limit )); then ((high_value_tx+=1)); fi
  done < "$filepath"
done
printf '# Payment Ledger Audit Report\n'
printf -- '-Maintainer ID: %s\n' "$maintainer_id"
printf -- '-Total Transactions: %s\n' "$total_tx"
printf -- '-Approved Volume: $%s\n' "$approved_volume"
printf -- '-Flagged or Declined: %s\n' "$total_issues"
printf -- '-High-Value Transactions (>%s): %s\n' "$high_value_limit" "$high_value_tx"
printf '\n## Breakdown by Category\n'
for category in "${!cat_tx[@]}"; do
  issues=${cat_issues["$category"]:-0}; tag=CLEAR
  (( issues > 0 )) && tag=REVIEW
  printf -- '-%s: %s transactions ($%s approved, %s issues) [%s]\n' "$category" "${cat_tx[$category]}" "${cat_approved[$category]:-0}" "$issues" "$tag"
done | sort
