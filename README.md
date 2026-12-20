# ZPHS Draksharama – School Library App (Flutter)

Offline Android library app for Zilla Parishad High School, Draksharama: textbooks and chapter books,
students by class/section, QR-based issue/return, fines, reports and backup. Everything is stored locally in SQLite. No server, no internet.

> **Note:** this project was written without access to a Flutter SDK, so it has not been compiled yet.
> If the first build shows analyzer errors, fix them or paste them back for a quick patch.

## Get the APK (easiest: GitHub builds it for you)

1. Create a new GitHub repo and push this folder.
2. Open the **Actions** tab → **Build Android APK** (runs on every push, or click *Run workflow*).
3. When it finishes, download the **smart-library-apk** artifact → `app-release.apk` → install on your phone.

## Build locally

Requires Flutter 3.24+ (tested target: 3.24.5), Android SDK, Python 3.

```bash
python tool/setup_android.py      # creates android/, sets app name, package com.zphs.draksharama, camera permission
flutter pub get
flutter run                       # debug on a connected phone
flutter build apk --release       # -> build/app/outputs/flutter-apk/app-release.apk
```

Install: copy the APK to the phone, open it, allow "install unknown apps". Allow camera when asked.

## Demo accounts

| Role      | Username    | Password      |
|-----------|-------------|---------------|
| Headmaster / Admin | `admin`     | `Admin@123`   |
| Librarian (Teacher In-charge) | `librarian` | `Lib@123`     |
| Student   | `student`   | `Student@123` |

New students registered in the app get a login automatically: username = admission number (lower-case),
password = `Student@123`. Passwords are stored as salted SHA-256 hashes.

## Features

- Role-based access (Admin / Librarian / Student), remember-login, logout
- Dashboard with live stats, pie chart (availability), bar chart (monthly issues/returns), recent transactions
- Books: textbooks, chapter books, story books etc. with subject, class and medium; add/edit/delete (blocked if active loans), search, filters by type/class/availability, sort
- Students: admission no., roll no., class & section, father/guardian, parent phone; duplicate admission-number and roll-number checks; history, current loans, fines
- Librarians (admin): add/edit/delete, activate/deactivate, set password
- QR: unique `BOOK:<code>` per book, shown on detail screen, save PNG, share, print label (PDF), camera scan with
  manual-code fallback, "Book not found" / invalid-QR handling
- Issue (7 days) and Return (₹1/day fine; change in `lib/core/constants/app_constants.dart`) inside SQLite transactions; no double return, no issue at zero stock
- Fines: pending / paid, mark paid with date + mode (Cash/UPI/Other) – local record only
- Reports (8 types): date filter, search, sort, PDF export, CSV export, print
- Settings: dark mode, change password, backup / restore database, clear demo data
- Student view only ever shows that student's own data

## Not included (honest list)

- Local push notifications for due dates (an overdue badge/status is shown in-app instead)
- Book cover image / profile photo upload
- Search history
- Custom launcher icon (default Flutter icon; add `flutter_launcher_icons` if wanted)

## Structure

```
lib/
  main.dart, app.dart
  core/        theme, constants, utils (hashing, validators), shared widgets, core.dart barrel
  database/    database_helper.dart, database_migrations.dart (schema, indexes, demo seed)
  models/      models.dart (User, Book, Student, Librarian, Loan, FinePayment)
  repositories/ auth, book, student, librarian, loan (loans + fines + stats)
  providers/   app_state.dart (session, theme, data-refresh signal)
  services/    qr_service, report_service, backup_service
  screens/     login, admin (staff shell, dashboard, more), student, books, students,
               qr_scanner, transactions, fines, reports, settings
tool/setup_android.py   generates + patches the android/ folder
.github/workflows/build-apk.yml   cloud APK build
```

## Database schema (SQLite, version 1, foreign keys ON)

- **users**(id, username UNIQUE, password_hash, full_name, role, student_id→students, is_active, created_at)
- **books**(id, book_code UNIQUE, title, author, publisher, isbn, category(type), subject, class_level, language, edition, publication_year,
  total_copies, available_copies, shelf_number, description, created_at)
- **students**(id, admission_number UNIQUE, roll_number, name, class_name, section, gender, dob, father_name, parent_phone, address, created_at)
- **librarians**(id, employee_id UNIQUE, name, email, phone, user_id→users)
- **loans**(id, book_id→books, student_id→students, issue_date, due_date, return_date, fine, status ISSUED|RETURNED)
- **fine_payments**(id, loan_id→loans, amount, payment_date, payment_mode, status PENDING|PAID)

`OVERDUE` is derived at read time (not returned and due date before today). Indexes on titles, authors,
names, loan book/student/status and fine loan/status. Migrations: bump `Migrations.version` and add an
`if (oldVersion < N)` block in `onUpgrade`.

## Test checklist

See `docs/TESTING.md`.
