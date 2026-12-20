import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/helpers.dart';

class Migrations {
  /// Bump this and add an `if (oldVersion < N)` block in [onUpgrade] for schema changes.
  static const version = 1;

  static Future<void> onCreate(Database db, int v) async {
    await db.execute('''
      CREATE TABLE students(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        admission_number TEXT NOT NULL UNIQUE,
        roll_number TEXT NOT NULL,
        name TEXT NOT NULL,
        class_name TEXT NOT NULL,
        section TEXT,
        gender TEXT,
        dob TEXT,
        father_name TEXT,
        parent_phone TEXT,
        address TEXT,
        created_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        student_id INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE
      )''');
    await db.execute('''
      CREATE TABLE books(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_code TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        author TEXT NOT NULL,
        publisher TEXT,
        isbn TEXT,
        category TEXT NOT NULL,
        subject TEXT,
        class_level TEXT,
        language TEXT,
        edition TEXT,
        publication_year INTEGER,
        total_copies INTEGER NOT NULL CHECK(total_copies >= 0),
        available_copies INTEGER NOT NULL CHECK(available_copies >= 0),
        shelf_number TEXT,
        description TEXT,
        created_at TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE librarians(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        email TEXT,
        phone TEXT,
        user_id INTEGER NOT NULL,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
      )''');
    await db.execute('''
      CREATE TABLE loans(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        student_id INTEGER NOT NULL,
        issue_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        return_date TEXT,
        fine INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'ISSUED',
        FOREIGN KEY(book_id) REFERENCES books(id) ON DELETE CASCADE,
        FOREIGN KEY(student_id) REFERENCES students(id) ON DELETE CASCADE
      )''');
    await db.execute('''
      CREATE TABLE fine_payments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan_id INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        payment_date TEXT,
        payment_mode TEXT,
        status TEXT NOT NULL DEFAULT 'PENDING',
        FOREIGN KEY(loan_id) REFERENCES loans(id) ON DELETE CASCADE
      )''');

    await db.execute('CREATE INDEX idx_books_title ON books(title)');
    await db.execute('CREATE INDEX idx_books_author ON books(author)');
    await db.execute('CREATE INDEX idx_students_name ON students(name)');
    await db.execute('CREATE INDEX idx_students_class ON students(class_name, section)');
    await db.execute('CREATE INDEX idx_books_class ON books(class_level)');
    await db.execute('CREATE INDEX idx_loans_book ON loans(book_id)');
    await db.execute('CREATE INDEX idx_loans_student ON loans(student_id)');
    await db.execute('CREATE INDEX idx_loans_status ON loans(status)');
    await db.execute('CREATE INDEX idx_fines_loan ON fine_payments(loan_id)');
    await db.execute('CREATE INDEX idx_fines_status ON fine_payments(status)');

    await Seed.run(db);
  }

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Example for future versions:
    // if (oldVersion < 2) { await db.execute('ALTER TABLE books ADD COLUMN cover_path TEXT'); }
  }
}

class Seed {
  static Future<void> run(Database db) async {
    final now = DateTime.now();
    String at(int daysFromNow) => sqlDateTime(now.add(Duration(days: daysFromNow)));
    String day(int daysFromNow) => sqlDay(now.add(Duration(days: daysFromNow)));
    final created = sqlDateTime(now);

    // Books: title, author, publisher, category, subject, class, language, edition, year, copies, shelf
    final books = <List<Object>>[
      ['Telugu Vachakam', 'SCERT Andhra Pradesh', 'SCERT AP', 'Textbook', 'Telugu', 'Class 8', 'Telugu', '2023 Ed.', 2023, 12, 'T-01'],
      ['Mathematics', 'SCERT Andhra Pradesh', 'SCERT AP', 'Textbook', 'Mathematics', 'Class 9', 'English', '2023 Ed.', 2023, 10, 'M-01'],
      ['Physical Science', 'SCERT Andhra Pradesh', 'SCERT AP', 'Textbook', 'Physical Science', 'Class 10', 'English', '2023 Ed.', 2023, 10, 'S-01'],
      ['Social Studies', 'SCERT Andhra Pradesh', 'SCERT AP', 'Textbook', 'Social Studies', 'Class 7', 'Telugu', '2023 Ed.', 2023, 8, 'SS-01'],
      ['Panchatantra Stories', 'Vishnu Sharma', 'Children Book Trust', 'Story Book', 'General', 'Class 6', 'Telugu', '1st', 2015, 4, 'ST-01'],
      ['The Jungle Book (Chapter Book)', 'Rudyard Kipling', 'Penguin Readers', 'Chapter Book', 'English', 'Class 7', 'English', '1st', 2014, 5, 'CB-01'],
      ['Wings of Fire (Students Edition)', 'A. P. J. Abdul Kalam', 'Universities Press', 'Biography', 'General', 'All Classes', 'English', '1st', 2010, 3, 'B-01'],
      ['Chandamama Kathalu', 'Chandamama Publications', 'Chandamama', 'Story Book', 'Telugu', 'All Classes', 'Telugu', '1st', 2012, 3, 'ST-02'],
      ['Oxford Student Dictionary', 'Oxford University Press', 'Oxford', 'Dictionary', 'English', 'All Classes', 'English', '5th', 2019, 2, 'R-01'],
      ['General Knowledge Digest', 'Manorama Publications', 'Manorama', 'General Knowledge', 'General', 'All Classes', 'English', '1st', 2022, 3, 'GK-01'],
    ];
    for (var i = 0; i < books.length; i++) {
      final b = books[i];
      await db.insert('books', {
        'book_code': 'BK${(i + 1).toString().padLeft(3, '0')}',
        'title': b[0],
        'author': b[1],
        'publisher': b[2],
        'isbn': '',
        'category': b[3],
        'subject': b[4],
        'class_level': b[5],
        'language': b[6],
        'edition': b[7],
        'publication_year': b[8],
        'total_copies': b[9],
        'available_copies': b[9],
        'shelf_number': b[10],
        'description': 'Sample book added for demonstration.',
        'created_at': created,
      });
    }

    // Students: admission, roll, name, class, section, gender, father, parent phone
    final students = <List<Object>>[
      ['ADM2024001', '1', 'Ravi Teja', '8', 'A', 'Male', 'Ch. Venkata Rao', '9876543210'],
      ['ADM2024002', '2', 'Sneha Reddy', '8', 'A', 'Female', 'K. Srinivas Reddy', '9876543211'],
      ['ADM2023014', '5', 'Kiran Kumar', '9', 'B', 'Male', 'P. Satyanarayana', '9876543212'],
      ['ADM2022007', '11', 'Priya Sharma', '10', 'C', 'Female', 'M. Ramesh Sharma', '9876543213'],
    ];
    for (final s in students) {
      await db.insert('students', {
        'admission_number': s[0],
        'roll_number': s[1],
        'name': s[2],
        'class_name': s[3],
        'section': s[4],
        'gender': s[5],
        'dob': '',
        'father_name': s[6],
        'parent_phone': s[7],
        'address': 'Draksharama',
        'created_at': created,
      });
    }

    // Users
    await db.insert('users', {
      'username': 'admin',
      'password_hash': hashPassword('Admin@123'),
      'full_name': 'System Administrator',
      'role': AppConst.roleAdmin,
      'is_active': 1,
      'created_at': created,
    });
    final libUser = await db.insert('users', {
      'username': 'librarian',
      'password_hash': hashPassword('Lib@123'),
      'full_name': 'Lakshmi Devi',
      'role': AppConst.roleLibrarian,
      'is_active': 1,
      'created_at': created,
    });
    await db.insert('librarians', {
      'employee_id': 'STF001',
      'name': 'Lakshmi Devi',
      'email': '',
      'phone': '9000000001',
      'user_id': libUser,
    });
    await db.insert('users', {
      'username': 'student',
      'password_hash': hashPassword('Student@123'),
      'full_name': 'Ravi Teja',
      'role': AppConst.roleStudent,
      'student_id': 1,
      'is_active': 1,
      'created_at': created,
    });

    // Loans (book_id, student_id, issueOffset, dueOffset, returnOffset?, fine) - 7 day loans, Rs 1/day
    final loans = <List<int?>>[
      [1, 1, -45, -38, -35, 3],
      [2, 2, -80, -73, -77, 0],
      [3, 1, -12, -5, null, 0],
      [4, 1, -3, 4, null, 0],
      [5, 3, -5, 2, null, 0],
      [6, 2, -100, -93, -95, 0],
    ];
    for (final l in loans) {
      final returned = l[4] != null;
      final id = await db.insert('loans', {
        'book_id': l[0],
        'student_id': l[1],
        'issue_date': at(l[2]!),
        'due_date': day(l[3]!),
        'return_date': returned ? at(l[4]!) : null,
        'fine': l[5],
        'status': returned ? 'RETURNED' : 'ISSUED',
      });
      if (!returned) {
        await db.rawUpdate(
            'UPDATE books SET available_copies = available_copies - 1 WHERE id = ?', [l[0]]);
      }
      if (returned && (l[5] ?? 0) > 0) {
        await db.insert('fine_payments', {
          'loan_id': id,
          'amount': l[5],
          'payment_date': at(l[4]!),
          'payment_mode': 'Cash',
          'status': 'PAID',
        });
      }
    }
  }
}
