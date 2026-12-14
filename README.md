# attendance-system
A menu-driven attendance manager for the Linux terminal, written in Bash and AWK. Built as a group project for Operating Systems (SE-458), BS Software Engineering, Department of Computer Science (UBIT), University of Karachi.

It needs no extra software: everything runs on tools that ship with Linux (bash, awk, grep, sed, sort, cut, tar, cron, sha256sum, chmod).

Features
Secure login: admin password stored as a salted SHA-256 hash, never in plain text. Three failed attempts exit the program.
Student management: add, list, edit and delete students, with input validation (no empty fields, no commas, no duplicate roll numbers).
Attendance marking: mark Present / Absent / Late for the whole class in one pass. Press Enter for Present, Q to cancel without saving. Future dates and already-marked dates are refused.
Search and correction: find a student by roll number or part of a name, view their full attendance history, and fix a wrong entry.
Reports: attendance percentage per student, class summary, low-attendance list, daily report and monthly report. Any report can be saved as a text file.
Backup and restore: manual backups, restore with an automatic safety copy, and an optional daily automatic backup through cron. The newest 30 backups are kept.
Private data: data files are created with owner-only permissions (700 for folders, 600 for files).
Requirements
Linux (tested on Ubuntu) or WSL on Windows
Bash 4 or later and GNU coreutils (the scripts use GNU date -d, so macOS is not supported out of the box)
cron, only if you want automatic backups (sudo apt install cron)

Example report (with the sample data)
Roll     Name                   Section   Pres  Late    Abs  Total   Attend%
------------------------------------------------------------------------------
101      Ali Khan               A           11     0      1     12     91.7%
104      Ayesha Siddiqui        A            6     1      5     12     58.3%  LOW
107      Usman Tariq            A            7     0      5     12     58.3%  LOW
108      Hira Malik             A           12     0      0     12    100.0%

Attendance % = (Present + Late) / total days recorded x 100. Anything below 75% is flagged LOW. The threshold can be changed with LOW_THRESHOLD in lib/common.sh.

Project structure
attendance-system/
├── main.sh                # Login and main menu
├── lib/
│   └── common.sh          # Shared paths and helper functions
├── modules/
│   ├── students.sh        # Student records
│   ├── attendance.sh      # Attendance marking
│   ├── reports.sh         # Reports
│   ├── search.sh          # Search and corrections
│   └── backup.sh          # Backup, restore, cron
├── sample_data/           # Demo students.csv and attendance.csv
├── data/                  # Created at run time (not tracked by git)
├── backups/               # Backup archives (not tracked by git)
└── reports/               # Saved reports (not tracked by git)
Data formats
File	Format	Example
students.csv	roll,name,section	101,Ali Khan,A
attendance.csv	date,roll,status	2026-11-02,101,P
users.txt	username,salt,sha256(salt:password)	created automatically

Status codes: P = Present, A = Absent, L = Late.

Automatic daily backup

Choose Backup and Restore > Turn on automatic daily backup, enter an hour (0-23), and a cron job running main.sh --backup is installed. Results are logged in backups/backup.log. Choose the next option in the same menu to turn it off.

Testing

A quick manual checklist using the sample data:

Enter a wrong password three times: the program exits.
Add a student with a repeated roll number or an empty name: refused.
Mark a date twice: refused. Mark a new date with some A and L entries.
Check one student's percentage in the report by hand.
Correct an entry, then view that student's history.
Create a backup, empty data/students.csv, then restore: the students come back.
Run ls -l data/: files should show -rw-------.
Team
Member	Part	Files
Muhammad Umar	Student records	modules/students.sh
Asad Aftab Ahmed	Attendance marking	modules/attendance.sh
Muhammad Safiullah	Reports	modules/reports.sh
Maaz Bin Aamir	Search and corrections	modules/search.sh
Muhammad Safiullah	Login, menu and backup	main.sh, modules/backup.sh
Notes and limitations
Names and sections cannot contain commas, because the data is stored as plain CSV.
There is a single admin account; there are no per-teacher or per-class logins.
Data lives in local files, so back it up (or use the cron option) before moving machines.
