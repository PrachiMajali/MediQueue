// lib/models/token_model.dart

// Department is now a dynamic class instead of a fixed enum.
// New departments can be created at runtime with a custom name and prefix.
class Department {
  final String id;       // unique internal key e.g. "dept_1"
  final String prefix;   // token prefix letter(s) e.g. "G", "X", "CT"
  final String label;    // short name e.g. "OPD", "X-Ray"
  final String fullName; // full name e.g. "Out Patient Dept."
  final int colorIndex;  // index into the color palette list

  const Department({
    required this.id,
    required this.prefix,
    required this.label,
    required this.fullName,
    required this.colorIndex,
  });

  // ── Default departments (match original enum behaviour) ──────────────────
  static const Department opd = Department(
    id: 'opd',
    prefix: 'G',
    label: 'OPD',
    fullName: 'Out Patient Dept.',
    colorIndex: 0,
  );

  static const Department xray = Department(
    id: 'xray',
    prefix: 'X',
    label: 'X-Ray',
    fullName: 'X-Ray Department',
    colorIndex: 1,
  );

  static const Department scanning = Department(
    id: 'scanning',
    prefix: 'S',
    label: 'Scanning',
    fullName: 'Scanning Department',
    colorIndex: 2,
  );

  // Equality is based on id so provider maps work correctly
  @override
  bool operator ==(Object other) => other is Department && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// ── Token lifecycle states ───────────────────────────────────────────────────
enum TokenStatus { waiting, called, done }

// ── A single patient token ───────────────────────────────────────────────────
class TokenEntry {
  final String id;
  final String tokenNumber;
  final String patientName;
  final Department department;
  final DateTime issuedAt;
  TokenStatus status;

  TokenEntry({
    required this.id,
    required this.tokenNumber,
    required this.patientName,
    required this.department,
    required this.issuedAt,
    this.status = TokenStatus.waiting,
  });

  String get displayToken => tokenNumber;
}
