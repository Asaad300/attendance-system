#!/bin/bash
# ===== PART 3: REPORTS (Muhammad Safiullah, EB24210106081) =====
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

has_students() {
    [ -s "$STUDENTS_FILE" ] || { echo "No students found."; return 1; }
}

# Core AWK calculation. Output (CSV), one line per student:
# roll,name,section,present,late,absent,total,percent   (percent = -1 when no records)
# percent = (present + late) / total days x 100.  Optional $1 = YYYY-MM to limit to one month.
calc_table() {
    awk -F, -v m="$1" '
        FILENAME == ARGV[1] { roll[++n] = $1; name[$1] = $2; sec[$1] = $3; next }
        (m == "" || substr($1, 1, 7) == m) {
            r = $2
            if (!(r in name)) next
            if ($3 == "P") p[r]++; else if ($3 == "L") l[r]++; else if ($3 == "A") a[r]++
        }
        END {
            for (i = 1; i <= n; i++) {
                r = roll[i]; t = p[r] + l[r] + a[r]
                pct = (t > 0) ? (p[r] + l[r]) / t * 100 : -1
                printf "%s,%s,%s,%d,%d,%d,%d,%.1f\n", r, name[r], sec[r], p[r], l[r], a[r], t, pct
            }
        }' "$STUDENTS_FILE" "$ATT_FILE"
}

# Pretty-prints the CSV from calc_table (reads from a pipe)
print_table() {
    awk -F, -v th="$LOW_THRESHOLD" '
        BEGIN {
            printf "%-8s %-22s %-8s %5s %5s %6s %6s %9s\n", "Roll", "Name", "Section", "Pres", "Late", "Abs", "Total", "Attend%"
            print "------------------------------------------------------------------------------"
        }
        {
            pct  = ($8 < 0) ? "N/A" : sprintf("%.1f%%", $8)
            flag = ($8 >= 0 && $8 < th) ? "  LOW" : ""
            printf "%-8s %-22s %-8s %5d %5d %6d %6d %9s%s\n", $1, $2, $3, $4, $5, $6, $7, pct, flag
        }'
}

report_percentage() {
    has_students || return 1
    echo "=== ATTENDANCE PERCENTAGE REPORT ($(date +%F)) ==="
    calc_table | print_table
    echo "Formula: (Present + Late) / Total days x 100.  LOW = below ${LOW_THRESHOLD}%."
}

report_summary() {
    has_students || return 1
    local days students
    days=$(cut -d, -f1 "$ATT_FILE" | sort -u | grep -c .)
    students=$(grep -c . "$STUDENTS_FILE")
    echo "=== CLASS SUMMARY ($(date +%F)) ==="
    echo "Total students      : $students"
    echo "Days recorded       : $days"
    calc_table | awk -F, -v th="$LOW_THRESHOLD" '
        $8 >= 0 {
            n++; sum += $8
            if ($8 < th) low++
            if (n == 1 || $8 > max) { max = $8; maxn = $2 }
            if (n == 1 || $8 < min) { min = $8; minn = $2 }
        }
        END {
            if (n == 0) { print "No attendance recorded yet."; exit }
            printf "Average attendance  : %.1f%%\n", sum / n
            printf "Students below %d%%  : %d\n", th, low + 0
            printf "Highest attendance  : %s (%.1f%%)\n", maxn, max
            printf "Lowest attendance   : %s (%.1f%%)\n", minn, min
        }'
}

report_low() {
    has_students || return 1
    echo "=== LOW ATTENDANCE LIST (below ${LOW_THRESHOLD}%) ==="
    local rows
    rows=$(calc_table | awk -F, -v th="$LOW_THRESHOLD" '$8 >= 0 && $8 < th' | sort -t, -k8,8n)
    if [ -z "$rows" ]; then
        echo "No student is below ${LOW_THRESHOLD}%."
    else
        echo "$rows" | print_table
    fi
}

report_daily() {   # $1 = date
    has_students || return 1
    local d="$1"
    if ! D="$d" awk -F, '$1==ENVIRON["D"]{f=1} END{exit !f}' "$ATT_FILE"; then
        echo "No attendance recorded for $d."; return 1
    fi
    echo "=== DAILY ATTENDANCE REPORT: $d ==="
    D="$d" awk -F, '
        FILENAME == ARGV[1] { name[$1] = $2; order[++n] = $1; next }
        $1 == ENVIRON["D"] { st[$2] = $3; c[$3]++ }
        END {
            printf "%-8s %-25s %s\n", "Roll", "Name", "Status"
            print "------------------------------------------"
            for (i = 1; i <= n; i++) {
                r = order[i]
                s = (st[r] == "P") ? "Present" : (st[r] == "A") ? "Absent" : (st[r] == "L") ? "Late" : "-"
                printf "%-8s %-25s %s\n", r, name[r], s
            }
            print "------------------------------------------"
            printf "Present: %d   Absent: %d   Late: %d\n", c["P"], c["A"], c["L"]
        }' "$STUDENTS_FILE" "$ATT_FILE"
}

report_monthly() {   # $1 = YYYY-MM
    has_students || return 1
    local m="$1"
    if ! grep -q "^$m-" "$ATT_FILE"; then echo "No attendance recorded for $m."; return 1; fi
    echo "=== MONTHLY ATTENDANCE REPORT: $m ==="
    calc_table "$m" | print_table
}

# Show a report on screen and offer to save it as a text file
show_and_offer_save() {   # $1 = file label, rest = command
    local label="$1" out rc ans file
    shift
    out=$("$@"); rc=$?
    echo "$out"
    [ $rc -ne 0 ] && return
    echo
    read -rp "Save this report to a file? (y/n): " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
        file="$REPORT_DIR/${label}_$(date +%F_%H%M%S).txt"
        echo "$out" > "$file"
        echo "Saved to: $file"
    fi
}

reports_menu() {
    local c d m
    while true; do
        echo
        echo "===== REPORTS ====="
        echo " 1. Attendance percentage of every student"
        echo " 2. Class summary"
        echo " 3. Low attendance list (below ${LOW_THRESHOLD}%)"
        echo " 4. Daily report"
        echo " 5. Monthly report"
        echo " 6. Back"
        read -rp "Choose [1-6]: " c
        case "$c" in
            1) show_and_offer_save percentage report_percentage ;;
            2) show_and_offer_save summary report_summary ;;
            3) show_and_offer_save low_attendance report_low ;;
            4) read -rp "Date (YYYY-MM-DD) [today]: " d; d=$(trim "$d"); [ -z "$d" ] && d=$(date +%F)
               if is_valid_date "$d"; then show_and_offer_save "daily_$d" report_daily "$d"
               else echo "Invalid date."; fi ;;
            5) read -rp "Month (YYYY-MM) [this month]: " m; m=$(trim "$m"); [ -z "$m" ] && m=$(date +%Y-%m)
               if [[ "$m" =~ ^[0-9]{4}-(0[1-9]|1[0-2])$ ]]; then show_and_offer_save "monthly_$m" report_monthly "$m"
               else echo "Invalid month. Use YYYY-MM."; fi ;;
            6) return ;;
            *) echo "Invalid choice." ;;
        esac
    done
}
