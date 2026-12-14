#!/bin/bash
# ===== PART 4: SEARCH AND CORRECTIONS (Maaz Bin Aamir) =====
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

search_student() {
    echo "--- Search Student ---"
    local q res
    read -rp "Roll number or name (part of a name is fine): " q; q=$(trim "$q")
    [ -z "$q" ] && { echo "Nothing typed."; return; }
    res=$(Q="$q" awk -F, '
        BEGIN { q = tolower(ENVIRON["Q"]) }
        tolower($1) == q || index(tolower($2), q) { printf "%-8s %-25s %s\n", $1, $2, $3 }
    ' "$STUDENTS_FILE")
    if [ -z "$res" ]; then
        echo "No student found."
    else
        printf "%-8s %-25s %s\n" "Roll" "Name" "Section"
        echo "$res"
    fi
}

view_history() {
    echo "--- Student Attendance History ---"
    local roll name
    read -rp "Roll number: " roll; roll=$(trim "$roll")
    if ! student_exists "$roll"; then echo "No student with roll number $roll."; return; fi
    name=$(R="$roll" awk -F, '$1==ENVIRON["R"]{print $2}' "$STUDENTS_FILE")
    echo "Attendance history of $roll - $name"
    echo "------------------------------------------"
    R="$roll" awk -F, '$2==ENVIRON["R"]' "$ATT_FILE" | sort -t, -k1,1 | awk -F, '
        {
            w = ($3 == "P") ? "Present" : ($3 == "A") ? "Absent" : "Late"
            printf "%s  %s\n", $1, w
            c[$3]++; t++
        }
        END {
            if (t == 0) { print "No attendance records yet."; exit }
            print "------------------------------------------"
            printf "Present: %d  Late: %d  Absent: %d  Total: %d\n", c["P"], c["L"], c["A"], t
            printf "Attendance: %.1f%%\n", (c["P"] + c["L"]) / t * 100
        }'
}

correct_entry() {
    echo "--- Correct an Attendance Entry ---"
    local roll date cur new tmp
    read -rp "Roll number: " roll; roll=$(trim "$roll")
    if ! student_exists "$roll"; then echo "No student with roll number $roll."; return; fi
    read -rp "Date of the wrong entry (YYYY-MM-DD): " date; date=$(trim "$date")
    is_valid_date "$date" || { echo "Invalid date."; return; }
    cur=$(R="$roll" D="$date" awk -F, '$1==ENVIRON["D"] && $2==ENVIRON["R"]{print $3}' "$ATT_FILE")
    if [ -z "$cur" ]; then echo "No record for $roll on $date."; return; fi
    echo "Current status: $(status_word "$cur")"
    read -rp "New status (P/A/L): " new
    new=$(echo "$new" | tr 'a-z' 'A-Z')
    case "$new" in P|A|L) ;; *) echo "Invalid status. Nothing changed."; return ;; esac
    tmp=$(mktemp)
    R="$roll" D="$date" S="$new" awk -F, -v OFS=, \
        '$1==ENVIRON["D"] && $2==ENVIRON["R"]{$3=ENVIRON["S"]} 1' "$ATT_FILE" > "$tmp"
    cat "$tmp" > "$ATT_FILE"; rm -f "$tmp"
    echo "Updated: $roll on $date is now $(status_word "$new")."
}

search_menu() {
    local c
    while true; do
        echo
        echo "===== SEARCH / CORRECT RECORDS ====="
        echo " 1. Find a student (roll number or name)"
        echo " 2. View a student's attendance history"
        echo " 3. Correct a wrong attendance entry"
        echo " 4. Back"
        read -rp "Choose [1-4]: " c
        case "$c" in
            1) search_student ;;
            2) view_history ;;
            3) correct_entry ;;
            4) return ;;
            *) echo "Invalid choice." ;;
        esac
    done
}
