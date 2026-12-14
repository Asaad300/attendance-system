#!/bin/bash
# Shared settings and helper functions (used by every module)

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_DIR="$BASE_DIR/data"
BACKUP_DIR="$BASE_DIR/backups"
REPORT_DIR="$BASE_DIR/reports"
STUDENTS_FILE="$DATA_DIR/students.csv"
ATT_FILE="$DATA_DIR/attendance.csv"
USERS_FILE="$DATA_DIR/users.txt"
LOW_THRESHOLD=75

# Create folders/files if missing and lock down permissions (owner only)
init_files() {
    mkdir -p "$DATA_DIR" "$BACKUP_DIR" "$REPORT_DIR"
    touch "$STUDENTS_FILE" "$ATT_FILE"
    chmod 700 "$DATA_DIR" "$BACKUP_DIR" "$REPORT_DIR"
    chmod 600 "$STUDENTS_FILE" "$ATT_FILE"
    [ -f "$USERS_FILE" ] && chmod 600 "$USERS_FILE"
    return 0
}

pause() { echo; read -rp "Press Enter to continue..." _; }

# Remove leading/trailing spaces
trim() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# Text must not be empty and must not contain commas or backslashes (would break the CSV)
is_clean() { [[ -n "${1// /}" && "$1" != *,* && "$1" != *\\* ]]; }

# Accepts only real dates in YYYY-MM-DD format
is_valid_date() {
    [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && [ "$(date -d "$1" +%F 2>/dev/null)" = "$1" ]
}

student_exists() { R="$1" awk -F, '$1==ENVIRON["R"]{f=1} END{exit !f}' "$STUDENTS_FILE"; }

status_word() {
    case "$1" in
        P) echo "Present" ;;
        A) echo "Absent" ;;
        L) echo "Late" ;;
        *) echo "Unknown" ;;
    esac
}
