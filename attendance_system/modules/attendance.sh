#!/bin/bash
# ===== PART 2: ATTENDANCE MARKING (Asad Aftab Ahmed) =====
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

mark_attendance() {
    echo "--- Mark Attendance ---"
    if [ ! -s "$STUDENTS_FILE" ]; then echo "No students found. Add students first."; return; fi

    local today date tmp roll name section st
    today=$(date +%F)
    read -rp "Date (YYYY-MM-DD) [$today]: " date
    date=$(trim "$date"); [ -z "$date" ] && date="$today"
    is_valid_date "$date" || { echo "Invalid date. Use YYYY-MM-DD."; return; }
    if [[ "$date" > "$today" ]]; then echo "Cannot mark attendance for a future date."; return; fi

    # The same date cannot be marked twice
    if D="$date" awk -F, '$1==ENVIRON["D"]{f=1} END{exit !f}' "$ATT_FILE"; then
        echo "Attendance for $date is already marked."
        echo "Use 'Search / Correct Records' to fix a single entry."
        return
    fi

    echo "Type P (Present), A (Absent) or L (Late) for each student."
    echo "Press Enter for P. Type Q to cancel without saving."
    tmp=$(mktemp)
    # Students are read on file descriptor 3 so the keyboard stays free for answers
    while IFS=, read -r roll name section <&3 || [ -n "$roll" ]; do
        while true; do
            read -rp "  $roll - $name [P]: " st
            st=$(echo "${st:-P}" | tr 'a-z' 'A-Z')
            case "$st" in
                P|A|L) echo "$date,$roll,$st" >> "$tmp"; break ;;
                Q) echo "Cancelled. Nothing was saved."; rm -f "$tmp"; return ;;
                *) echo "    Please type P, A, L or Q." ;;
            esac
        done
    done 3< "$STUDENTS_FILE"

    cat "$tmp" >> "$ATT_FILE"; rm -f "$tmp"
    echo
    echo "Attendance saved for $date:"
    D="$date" awk -F, '$1==ENVIRON["D"]{c[$3]++}
        END{printf "  Present: %d   Absent: %d   Late: %d\n", c["P"], c["A"], c["L"]}' "$ATT_FILE"
}
