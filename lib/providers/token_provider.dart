// lib/providers/token_provider.dart

import 'package:flutter/material.dart';
import '../models/token_model.dart';

class TokenProvider extends ChangeNotifier {
  // ── Department registry ───────────────────────────────────────────────────
  // Starts with the three defaults; new ones are appended at runtime.
  final List<Department> _departments = [
    Department.opd,
    Department.xray,
    Department.scanning,
  ];

  // Counter to generate unique dept ids for user-created departments
  int _deptIdCounter = 3;

  // ── Per-department counters & currently-called token ─────────────────────
  // Keyed by Department.id (String) so new departments slot right in.
  final Map<String, int> _counters = {
    'opd': 0,
    'xray': 0,
    'scanning': 0,
  };

  final Map<String, TokenEntry?> _currentCalled = {
    'opd': null,
    'xray': null,
    'scanning': null,
  };

  // ── All tokens ────────────────────────────────────────────────────────────
  final List<TokenEntry> _tokens = [];

  // ── Public getters ────────────────────────────────────────────────────────

  /// Live list of all departments (default + user-created)
  List<Department> get departments => List.unmodifiable(_departments);

  List<TokenEntry> get allTokens => List.unmodifiable(_tokens);

  List<TokenEntry> waitingTokens(Department dept) => _tokens
      .where((t) => t.department == dept && t.status == TokenStatus.waiting)
      .toList();

  List<TokenEntry> calledTokens(Department dept) => _tokens
      .where((t) => t.department == dept && t.status == TokenStatus.called)
      .toList();

  List<TokenEntry> allWaiting() =>
      _tokens.where((t) => t.status == TokenStatus.waiting).toList();

  TokenEntry? currentCalled(Department dept) => _currentCalled[dept.id];

  int waitingCount(Department dept) => waitingTokens(dept).length;

  int totalWaiting() =>
      _tokens.where((t) => t.status == TokenStatus.waiting).length;

  String nextTokenPreview(Department dept) {
    final next = (_counters[dept.id] ?? 0) + 1;
    return '${dept.prefix}${next.toString().padLeft(3, '0')}';
  }

  // ── Add a new department ──────────────────────────────────────────────────
  /// Creates a new department and registers its counter + called slot.
  /// Returns the created Department so the caller can react to it.
  Department addDepartment({
    required String label,
    required String prefix,
    required String fullName,
  }) {
    _deptIdCounter++;
    final id = 'dept_$_deptIdCounter';

    // Pick the next color index (cycles through the palette)
    final colorIndex = _departments.length % _departmentColorCount;

    final dept = Department(
      id: id,
      prefix: prefix.toUpperCase(),
      label: label,
      fullName: fullName,
      colorIndex: colorIndex,
    );

    _departments.add(dept);
    _counters[id] = 0;
    _currentCalled[id] = null;

    notifyListeners();
    return dept;
  }

  // How many colors are in the palette (must match DeptColors.palette length)
  static const int _departmentColorCount = 6;

  // ── Issue a token ─────────────────────────────────────────────────────────
  TokenEntry issueToken(String patientName, Department dept) {
    _counters[dept.id] = (_counters[dept.id] ?? 0) + 1;
    final serial = _counters[dept.id]!.toString().padLeft(3, '0');
    final tokenNumber = '${dept.prefix}$serial';

    final entry = TokenEntry(
      id: '${dept.id}_${_counters[dept.id]}',
      tokenNumber: tokenNumber,
      patientName: patientName.trim().isEmpty ? 'Patient' : patientName.trim(),
      department: dept,
      issuedAt: DateTime.now(),
    );

    _tokens.insert(0, entry);
    notifyListeners();
    return entry;
  }

  // ── Call a token ──────────────────────────────────────────────────────────
  void callToken(String tokenId) {
    final idx = _tokens.indexWhere((t) => t.id == tokenId);
    if (idx == -1) return;
    final token = _tokens[idx];
    token.status = TokenStatus.called;
    _currentCalled[token.department.id] = token;
    notifyListeners();
  }

  // ── Mark token as done ────────────────────────────────────────────────────
  void markDone(String tokenId) {
    final idx = _tokens.indexWhere((t) => t.id == tokenId);
    if (idx == -1) return;
    final dept = _tokens[idx].department;
    _tokens[idx].status = TokenStatus.done;
    if (_currentCalled[dept.id]?.id == tokenId) {
      _currentCalled[dept.id] = null;
    }
    notifyListeners();
  }

  // ── Reset all ─────────────────────────────────────────────────────────────
  void resetAll() {
    _tokens.clear();
    for (final dept in _departments) {
      _counters[dept.id] = 0;
      _currentCalled[dept.id] = null;
    }
    notifyListeners();
  }
}

// ── Shared color palette for departments ─────────────────────────────────────
// Each entry is (accent, light background) pair.
// colorIndex in Department points into this list.
class DeptColors {
  static const List<({Color accent, Color light, Color text})> palette = [
    // 0 — blue (OPD)
    (
      accent: Color(0xFF185FA5),
      light: Color(0xFFE6F1FB),
      text: Color(0xFF0C447C)
    ),
    // 1 — green (X-Ray)
    (
      accent: Color(0xFF3B6D11),
      light: Color(0xFFEAF3DE),
      text: Color(0xFF27500A)
    ),
    // 2 — amber (Scanning)
    (
      accent: Color(0xFF854F0B),
      light: Color(0xFFFAEEDA),
      text: Color(0xFF633806)
    ),
    // 3 — purple (custom dept slot 1)
    (
      accent: Color(0xFF534AB7),
      light: Color(0xFFEEEDFE),
      text: Color(0xFF3C3489)
    ),
    // 4 — teal (custom dept slot 2)
    (
      accent: Color(0xFF0F6E56),
      light: Color(0xFFE1F5EE),
      text: Color(0xFF085041)
    ),
    // 5 — coral (custom dept slot 3)
    (
      accent: Color(0xFF993C1D),
      light: Color(0xFFFAECE7),
      text: Color(0xFF712B13)
    ),
  ];

  static Color accent(Department dept) =>
      palette[dept.colorIndex % palette.length].accent;

  static Color light(Department dept) =>
      palette[dept.colorIndex % palette.length].light;

  static Color text(Department dept) =>
      palette[dept.colorIndex % palette.length].text;
}
