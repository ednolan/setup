#!/usr/bin/env bash
# Print the ISO 8601 week table for a year (default: current year).
# Pure bash arithmetic, so it works with both GNU and BSD/macOS userlands.

set -euo pipefail

year=${1:-$(date +%Y)}

if [[ $# -gt 1 || ! $year =~ ^[0-9]{1,4}$ ]] || (( 10#$year < 1 )); then
    echo "usage: ${0##*/} [YEAR]   (1-9999, default: current year)" >&2
    exit 2
fi
year=$((10#$year))

# Days since 1970-01-01 for a proleptic Gregorian date (Hinnant's algorithm).
days_from_civil() {
    local y=$1 m=$2 d=$3
    (( m <= 2 )) && (( y -= 1 ))
    local era=$(( (y >= 0 ? y : y - 399) / 400 ))
    local yoe=$(( y - era * 400 ))
    local doy=$(( (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1 ))
    local doe=$(( yoe * 365 + yoe / 4 - yoe / 100 + doy ))
    echo $(( era * 146097 + doe - 719468 ))
}

# Inverse of the above; prints YYYY-MM-DD.
civil_from_days() {
    local z=$(( $1 + 719468 ))
    local era=$(( (z >= 0 ? z : z - 146096) / 146097 ))
    local doe=$(( z - era * 146097 ))
    local yoe=$(( (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 ))
    local doy=$(( doe - (365 * yoe + yoe / 4 - yoe / 100) ))
    local mp=$(( (5 * doy + 2) / 153 ))
    local d=$(( doy - (153 * mp + 2) / 5 + 1 ))
    local m=$(( mp < 10 ? mp + 3 : mp - 9 ))
    local y=$(( yoe + era * 400 + (m <= 2 ? 1 : 0) ))
    printf '%04d-%02d-%02d' "$y" "$m" "$d"
}

# Monday of ISO week 1: the week containing January 4th.
week1_monday() {
    local jan4
    jan4=$(days_from_civil "$1" 1 4)
    echo $(( jan4 - ((jan4 + 3) % 7 + 7) % 7 ))   # 1970-01-01 was a Thursday
}

row() {  # ISO year, week number, monday (days since epoch)
    printf '%04d-W%02d  %-10s  %-10s\n' "$1" "$2" "$(civil_from_days "$3")" "$(civil_from_days $(( $3 + 6 )))"
}

prev=$(week1_monday $(( year - 1 )))
start=$(week1_monday "$year")
next=$(week1_monday $(( year + 1 )))
weeks=$(( (next - start) / 7 ))

printf '%-8s  %-10s  %-10s\n' "Week" "From" "To"
row $(( year - 1 )) $(( (start - prev) / 7 )) $(( start - 7 ))
for (( w = 1; w <= weeks; w++ )); do
    row "$year" "$w" $(( start + (w - 1) * 7 ))
done
row $(( year + 1 )) 1 "$next"
