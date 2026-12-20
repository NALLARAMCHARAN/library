# Test checklist

Tick each item on a real phone. Seed data: 10 books (BK001–BK010), 4 students (Class 8–10), 1 overdue loan (student, BK003).

| # | Test | Expected |
|---|------|----------|
| 1 | Login admin / librarian / student | Correct home screen per role |
| 2 | Wrong password; empty fields | Friendly validation / error message |
| 3 | Add book | Appears in list; QR visible on detail; code auto-suggested |
| 4 | Add book with existing code | "Book code … already exists" |
| 5 | Edit book (change total copies) | Available copies adjust; cannot go below issued count |
| 6 | Delete book with active loan (admin) | Blocked with message |
| 7 | Delete book without loans | Removed |
| 8 | New admission; duplicate admission no. / roll no. in same class | Saved; duplicates rejected; login created |
| 9 | Edit student | Details updated |
| 10 | Save / share / print QR | PNG saved, share sheet opens, print preview opens |
| 11 | Scan QR (Scan QR screen) | Book sheet with availability, Issue/Return buttons |
| 12 | Scan invalid QR / enter unknown code | "Invalid QR code" / "Book not found" |
| 13 | Issue book | Loan created, due = +7 days, available −1 |
| 14 | Issue when 0 copies / same student same book | Blocked with message |
| 15 | Return overdue book (student's BK003) | Fine = days × ₹1, available +1, fine pending |
| 16 | Return same transaction again | Not possible (no longer active) |
| 17 | Fines → Mark paid (Cash/UPI/Other) | Moves to Paid with date + mode; totals update |
| 18 | Search/filter books and transactions | Lists update |
| 19 | Reports: open each, date filter, sort, export PDF/CSV | Files share / print |
| 20 | Kill and reopen app | All data still present |
| 21 | Airplane mode | Everything still works |
| 22 | Student login | Sees only own loans / fines; no edit options |
| 23 | Librarian login | No Librarians menu, no backup/restore/clear, no delete buttons |
| 24 | Backup, then restore | Data returns; user logged out |
