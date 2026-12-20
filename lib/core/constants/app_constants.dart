class AppConst {
  static const appName = 'ZPHS Draksharama';
  static const schoolFullName = 'Zilla Parishad High School';
  static const schoolPlace = 'Draksharama';
  static const tagline = 'School Library Management System';

  /// Lending rules - change here to update the whole app.
  static const loanDays = 7;
  static const finePerDay = 1;
  static const currency = '₹';

  static const roleAdmin = 'ADMIN';
  static const roleLibrarian = 'LIBRARIAN';
  static const roleStudent = 'STUDENT';

  static const defaultStudentPassword = 'Student@123';

  /// Type of book.
  static const categories = [
    'Textbook',
    'Chapter Book',
    'Story Book',
    'Reference Book',
    'General Knowledge',
    'Biography',
    'Dictionary',
    'Magazine',
    'Other',
  ];

  static const subjects = [
    'Telugu',
    'English',
    'Hindi',
    'Mathematics',
    'Physical Science',
    'Biological Science',
    'Social Studies',
    'General',
  ];

  static const classLevels = [
    'All Classes',
    'Class 1', 'Class 2', 'Class 3', 'Class 4', 'Class 5',
    'Class 6', 'Class 7', 'Class 8', 'Class 9', 'Class 10',
  ];

  static const languages = ['Telugu', 'English', 'Hindi', 'Bilingual'];

  static const classes = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10'];
  static const sections = ['A', 'B', 'C', 'D', 'E'];

  static const paymentModes = ['Cash', 'UPI', 'Other'];
}
