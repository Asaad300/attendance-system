#!/bin/bash
# ===== PART 5 (a): LOGIN AND MAIN MENU (Muhammad Safiullah, EB25210106083) =====
# Student Attendance Management System - University of Karachi, UBIT
# Usage:  ./main.sh            start the program
#         ./main.sh --backup   make a backup without logging in (used by cron)
#         ./main.sh --passwd   change the admin password
#         ./main.sh --help

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
for m in students attendance reports search backup; do
    source "$SCRIPT_DIR/modules/$m.sh"
done
init_files
trap 'echo; echo "Goodbye!"; exit 0' INT

# ---------- password handling (salted SHA-256) ----------
new_salt()      { head -c 8 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
hash_password() { printf '%s:%s' "$1" "$2" | sha256sum | cut -d' ' -f1; }   # $1=salt $2=password

ask_new_password() {   # sets NEW_PASS
    local p1 p2
    while true; do
        read -rsp "Choose a password (at least 6 characters): " p1; echo
        [ ${#p1} -lt 6 ] && { echo "Too short."; continue; }
        read -rsp "Repeat the password: " p2; echo
        [ "$p1" = "$p2" ] || { echo "Passwords do not match."; continue; }
        NEW_PASS="$p1"; return
    done
}

save_admin_password() {
    local salt; salt=$(new_salt)
    echo "admin,$salt,$(hash_password "$salt" "$NEW_PASS")" > "$USERS_FILE"
    chmod 600 "$USERS_FILE"
}

login() {
    if [ ! -s "$USERS_FILE" ]; then
        echo "First-time setup: create the password for user 'admin'."
        ask_new_password
        save_admin_password
        echo "Password saved."
    fi
    local attempt u p line salt stored
    for attempt in 1 2 3; do
        read -rp "Username: " u
        read -rsp "Password: " p; echo
        line=$(U="$u" awk -F, '$1==ENVIRON["U"]{print; exit}' "$USERS_FILE")
        if [ -n "$line" ]; then
            salt=$(echo "$line" | cut -d, -f2)
            stored=$(echo "$line" | cut -d, -f3)
            if [ "$(hash_password "$salt" "$p")" = "$stored" ]; then
                echo "Login successful."; return 0
            fi
        fi
        echo "Wrong username or password ($attempt/3)."
    done
    echo "Too many failed attempts. Exiting."
    return 1
}

usage() {
    echo "Usage: ./main.sh [--backup | --passwd | --help]"
}

main_menu() {
    local c
    while true; do
        echo
        echo "===== STUDENT ATTENDANCE SYSTEM ====="
        echo " 1. Manage Students"
        echo " 2. Mark Attendance"
        echo " 3. Search / Correct Records"
        echo " 4. Reports"
        echo " 5. Backup and Restore"
        echo " 6. Exit"
        read -rp "Choose an option [1-6]: " c
        case "$c" in
            1) students_menu ;;
            2) mark_attendance ;;
            3) search_menu ;;
            4) reports_menu ;;
            5) backup_menu ;;
            6) echo "Goodbye!"; exit 0 ;;
            *) echo "Invalid choice. Please type a number from 1 to 6." ;;
        esac
    done
}

case "${1:-}" in
    --backup)
        if create_backup quiet; then
            echo "$(date '+%F %T') automatic backup OK" >> "$BACKUP_DIR/backup.log"
        else
            echo "$(date '+%F %T') automatic backup FAILED" >> "$BACKUP_DIR/backup.log"; exit 1
        fi
        exit 0 ;;
    --passwd)
        login || exit 1
        ask_new_password; save_admin_password
        echo "Password changed."; exit 0 ;;
    --help|-h)
        usage; exit 0 ;;
    "") ;;
    *)  usage; exit 1 ;;
esac

login || exit 1
main_menu
