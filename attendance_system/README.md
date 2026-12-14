# Student Attendance Management System
University of Karachi, UBIT | Operating Systems (SE-458) | BSSE A Evening | Submitted to: Miss Nazish

A menu-driven attendance program for the Linux terminal, written in Bash and AWK.
It uses only tools that come with Linux (bash, awk, grep, sed, sort, cut, tar, cron, sha256sum, chmod).

## 1. Run it
```bash
unzip attendance_system.zip && cd attendance_system
chmod +x main.sh modules/*.sh lib/common.sh
cp sample_data/*.csv data/      # optional: load 10 demo students and 12 days of attendance
./main.sh
```
First run: you are asked to create a password for the user `admin` (minimum 6 characters).
Other commands: `./main.sh --backup` (backup without login, used by cron), `./main.sh --passwd`, `./main.sh --help`.

## 2. Folder layout
| Path | Purpose |
|---|---|
| main.sh | Login and main menu (Part 5) |
| lib/common.sh | Shared paths and helper functions |
| modules/students.sh | Student Records (Part 1) |
| modules/attendance.sh | Attendance Marking (Part 2) |
| modules/reports.sh | Reports (Part 3) |
| modules/search.sh | Search and Corrections (Part 4) |
| modules/backup.sh | Backup, Restore, cron (Part 5) |
| data/ | students.csv, attendance.csv, users.txt (created at run time, permissions 700/600) |
| backups/ | backup_DATE_TIME.tar.gz files (newest 30 kept) |
| reports/ | Saved report text files |
| sample_data/ | Demo CSV files |

## 3. Data formats
- `students.csv`: `roll,name,section` e.g. `101,Ali Khan,A`
- `attendance.csv`: `date,roll,status` e.g. `2026-11-02,101,P` (P = Present, A = Absent, L = Late)
- `users.txt`: `username,salt,sha256(salt:password)`. The password itself is never stored.

## 4. How to use
**Manage Students**: add (rejects empty fields, commas and repeated roll numbers), show, edit, delete.
**Mark Attendance**: pick a date (Enter = today). For each student press Enter for Present, or type A / L. Q cancels without saving. A date cannot be marked twice and future dates are refused.
**Search / Correct**: find by roll number or part of a name, view one student's history and percentage, fix a wrong entry.
**Reports**: percentage per student, class summary, low attendance list (below 75%), daily report, monthly report. Each can be saved to `reports/`.
**Backup and Restore**: create/list/restore backups, and turn on an automatic daily backup (cron). Restoring first saves a `_before-restore` copy of the current data.

Attendance % = (Present + Late) / total days recorded for that student x 100. Below 75% is marked LOW.

## 5. Automatic daily backup
Menu 5 > option 4 asks for an hour and installs a cron job that runs `main.sh --backup`.
If cron is missing on Ubuntu: `sudo apt install cron`. Results are logged in `backups/backup.log`.

## 6. Who built what
| Member | Seat | Part | Files |
|---|---|---|---|
| Muhammad Umar | EB25210106091 | Student Records | modules/students.sh |
| Asad Aftab Ahmed | EB25210106019 | Attendance Marking | modules/attendance.sh |
| Muhammad Safiullah | EB24210106081 | Reports | modules/reports.sh |
| Maaz Bin Aamir | EB25210106044 | Search and Corrections | modules/search.sh |
| Muhammad Safiullah | EB25210106083 | Login, Menu and Backup | main.sh, modules/backup.sh |

## 7. Test checklist (run on sample data)
1. Wrong password 3 times: program exits.
2. Add a student with a repeated roll number or empty name: refused.
3. Mark a date twice: refused. Mark a new date with some A and L entries.
4. Reports: check one student's percentage by hand.
5. Correct an entry, then view the student's history.
6. Create a backup, empty students.csv, restore: students come back.
7. `ls -l data/`: files must show `-rw-------`.
