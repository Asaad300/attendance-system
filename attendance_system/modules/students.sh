#!/bin/bash
# ===== PART 1: STUDENT RECORDS (Muhammad Umar) =====
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

add_student() {
    echo "--- Add Student ---"
    local roll name section
    read -rp "Roll number: " roll; roll=$(trim "$roll")
    if [[ ! "$roll" =~ ^[A-Za-z0-9_-]+$ ]]; then
        echo "Invalid roll number (use letters, digits, - and _ only; cannot be empty)."; return
    fi
    if student_exists "$roll"; then echo "Roll number $roll already exists."; return; fi
    read -rp "Name: " name; name=$(trim "$name")
    is_clean "$name" || { echo "Name cannot be empty or contain commas."; return; }
    read -rp "Section: " section; section=$(trim "$section")
    is_clean "$section" || { echo "Section cannot be empty or contain commas."; return; }
    echo "$roll,$name,$section" >> "$STUDENTS_FILE"
    echo "Student $roll added."
}

list_students() {
    if [ ! -s "$STUDENTS_FILE" ]; then echo "No students yet."; return; fi
    awk -F, '
        BEGIN { printf "%-8s %-25s %s\n", "Roll", "Name", "Section"
                print "------------------------------------------" }
        { printf "%-8s %-25s %s\n", $1, $2, $3; n++ }
        END { print "------------------------------------------"; print "Total students: " n }
    ' "$STUDENTS_FILE"
}

edit_student() {
    echo "--- Edit Student (roll number cannot be changed) ---"
    local roll cur_name cur_sec name section tmp
    read -rp "Roll number to edit: " roll; roll=$(trim "$roll")
    if ! student_exists "$roll"; then echo "No student with roll number $roll."; return; fi
    cur_name=$(R="$roll" awk -F, '$1==ENVIRON["R"]{print $2}' "$STUDENTS_FILE")
    cur_sec=$(R="$roll" awk -F, '$1==ENVIRON["R"]{print $3}' "$STUDENTS_FILE")
    read -rp "New name [$cur_name]: " name; name=$(trim "$name"); [ -z "$name" ] && name="$cur_name"
    read -rp "New section [$cur_sec]: " section; section=$(trim "$section"); [ -z "$section" ] && section="$cur_sec"
    is_clean "$name" && is_clean "$section" || { echo "Invalid input (no commas allowed)."; return; }
    tmp=$(mktemp)
    R="$roll" N="$name" S="$section" awk -F, -v OFS=, \
        '$1==ENVIRON["R"]{$2=ENVIRON["N"]; $3=ENVIRON["S"]} 1' "$STUDENTS_FILE" > "$tmp"
    cat "$tmp" > "$STUDENTS_FILE"; rm -f "$tmp"
    echo "Student $roll updated."
}

delete_student() {
    echo "--- Delete Student ---"
    local roll ans tmp
    read -rp "Roll number to delete: " roll; roll=$(trim "$roll")
    if ! student_exists "$roll"; then echo "No student with roll number $roll."; return; fi
    read -rp "Delete $roll permanently? (y/n): " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { echo "Cancelled."; return; }
    tmp=$(mktemp)
    R="$roll" awk -F, '$1!=ENVIRON["R"]' "$STUDENTS_FILE" > "$tmp"
    cat "$tmp" > "$STUDENTS_FILE"
    read -rp "Also delete this student's attendance records? (y/n) [y]: " ans
    if [[ "${ans:-y}" =~ ^[Yy]$ ]]; then
        R="$roll" awk -F, '$2!=ENVIRON["R"]' "$ATT_FILE" > "$tmp"
        cat "$tmp" > "$ATT_FILE"
    fi
    rm -f "$tmp"
    echo "Student $roll deleted."
}

students_menu() {
    local c
    while true; do
        echo
        echo "===== MANAGE STUDENTS ====="
        echo " 1. Add student"
        echo " 2. Show all students"
        echo " 3. Edit student"
        echo " 4. Delete student"
        echo " 5. Back"
        read -rp "Choose [1-5]: " c
        case "$c" in
            1) add_student ;;
            2) list_students ;;
            3) edit_student ;;
            4) delete_student ;;
            5) return ;;
            *) echo "Invalid choice." ;;
        esac
    done
}
