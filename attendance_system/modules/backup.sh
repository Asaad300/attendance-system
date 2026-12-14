#!/bin/bash
# ===== PART 5 (b): BACKUP AND RESTORE (Muhammad Safiullah, EB25210106083) =====
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

CRON_TAG="# attendance-auto-backup"

# $1 = "quiet" to print nothing, $2 = optional name suffix
create_backup() {
    mkdir -p "$BACKUP_DIR"
    local file="$BACKUP_DIR/backup_$(date +%F_%H%M%S)${2}.tar.gz"
    if tar -czf "$file" -C "$BASE_DIR" data; then
        chmod 600 "$file"
        [ "$1" = "quiet" ] || echo "Backup created: $file"
        # keep only the newest 30 backups
        ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | tail -n +31 | xargs -r rm -f --
        return 0
    fi
    echo "Backup failed." >&2
    return 1
}

list_backups() {
    local files
    files=$(ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null)
    if [ -z "$files" ]; then echo "No backups found."; return; fi
    echo "Backups (newest first):"
    echo "$files" | while read -r f; do
        printf "  %-45s %s\n" "$(basename "$f")" "$(du -h "$f" | cut -f1)"
    done
}

restore_backup() {
    local files i n chosen ans
    mapfile -t files < <(ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null)
    if [ ${#files[@]} -eq 0 ]; then echo "No backups found."; return; fi
    echo "Available backups (newest first):"
    for i in "${!files[@]}"; do printf " %2d) %s\n" $((i + 1)) "$(basename "${files[$i]}")"; done
    read -rp "Number to restore (0 = cancel): " n
    if ! { [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le "${#files[@]}" ]; }; then
        echo "Cancelled."; return
    fi
    chosen="${files[$((n - 1))]}"
    if ! tar -tzf "$chosen" 2>/dev/null | grep -q '^data/students.csv$'; then
        echo "That file is not a valid backup."; return
    fi
    read -rp "This will REPLACE the current data. Continue? (y/n): " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { echo "Cancelled."; return; }
    create_backup quiet "_before-restore"   # safety copy of the current data
    if tar -xzf "$chosen" -C "$BASE_DIR"; then
        init_files
        echo "Restored from $(basename "$chosen"). (Your previous data was saved as a '_before-restore' backup.)"
    else
        echo "Restore failed."
    fi
}

setup_cron() {
    if ! command -v crontab >/dev/null 2>&1; then
        echo "crontab is not installed. On Ubuntu run: sudo apt install cron"; return
    fi
    local h
    read -rp "Hour for the daily backup, 0-23 [20]: " h; h=${h:-20}
    if [[ ! "$h" =~ ^([0-9]|1[0-9]|2[0-3])$ ]]; then echo "Invalid hour."; return; fi
    ( crontab -l 2>/dev/null | grep -v "$CRON_TAG"
      echo "0 $h * * * \"$BASE_DIR/main.sh\" --backup $CRON_TAG" ) | crontab -
    echo "Automatic backup set: every day at $h:00."
}

remove_cron() {
    command -v crontab >/dev/null 2>&1 || { echo "crontab is not installed."; return; }
    ( crontab -l 2>/dev/null | grep -v "$CRON_TAG" ) | crontab -
    echo "Automatic backup removed."
}

backup_menu() {
    local c
    while true; do
        echo
        echo "===== BACKUP AND RESTORE ====="
        echo " 1. Create backup now"
        echo " 2. List backups"
        echo " 3. Restore from a backup"
        echo " 4. Turn on automatic daily backup (cron)"
        echo " 5. Turn off automatic daily backup"
        echo " 6. Back"
        read -rp "Choose [1-6]: " c
        case "$c" in
            1) create_backup ;;
            2) list_backups ;;
            3) restore_backup ;;
            4) setup_cron ;;
            5) remove_cron ;;
            6) return ;;
            *) echo "Invalid choice." ;;
        esac
    done
}
