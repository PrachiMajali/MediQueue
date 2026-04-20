// lib/screens/reception_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/token_model.dart';
import '../providers/token_provider.dart';

class ReceptionScreen extends StatefulWidget {
  const ReceptionScreen({super.key});

  @override
  State<ReceptionScreen> createState() => _ReceptionScreenState();
}

class _ReceptionScreenState extends State<ReceptionScreen> {
  final _nameController = TextEditingController();

  // Selected department — starts null, set once provider loads
  Department? _selectedDept;
  TokenEntry? _lastIssued;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // ── Issue token ───────────────────────────────────────────────────────────
  void _issueToken(TokenProvider prov) {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter patient name'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_selectedDept == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a department'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final token = prov.issueToken(name, _selectedDept!);
    setState(() {
      _lastIssued = token;
      _nameController.clear();
    });
  }

  // ── Add department dialog ─────────────────────────────────────────────────
  void _showAddDeptDialog(TokenProvider prov) {
    final labelCtrl   = TextEditingController();
    final prefixCtrl  = TextEditingController();
    final fullNameCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F1FB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add_business_rounded,
                  color: Color(0xFF185FA5), size: 18),
            ),
            const SizedBox(width: 10),
            Text('New Department',
                style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Short label
                _DialogField(
                  controller: labelCtrl,
                  label: 'Department Name',
                  hint: 'e.g. Cardiology',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (v.trim().length < 2) return 'Too short';
                    // Check duplicate label
                    final exists = prov.departments
                        .any((d) => d.label.toLowerCase() == v.trim().toLowerCase());
                    if (exists) return 'Department already exists';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                // Token prefix
                _DialogField(
                  controller: prefixCtrl,
                  label: 'Token Prefix (1–3 letters)',
                  hint: 'e.g. C  →  tokens: C001, C002…',
                  maxLength: 3,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (!RegExp(r'^[A-Za-z]{1,3}$').hasMatch(v.trim())) {
                      return 'Letters only, max 3';
                    }
                    // Check duplicate prefix
                    final exists = prov.departments
                        .any((d) => d.prefix.toLowerCase() == v.trim().toLowerCase());
                    if (exists) return 'Prefix already in use';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                // Full name
                _DialogField(
                  controller: fullNameCtrl,
                  label: 'Full Department Name',
                  hint: 'e.g. Cardiology Department',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    return null;
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Token IDs will be generated as: '
                  '[PREFIX]001, [PREFIX]002 …',
                  style: GoogleFonts.dmSans(
                      fontSize: 11, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.dmSans()),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final newDept = prov.addDepartment(
                label:    labelCtrl.text.trim(),
                prefix:   prefixCtrl.text.trim().toUpperCase(),
                fullName: fullNameCtrl.text.trim(),
              );
              // Auto-select the newly created department
              setState(() => _selectedDept = newDept);
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0A5C7A)),
            child: Text('Create', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TokenProvider>();

    // Auto-select first department if none selected yet
    if (_selectedDept == null && prov.departments.isNotEmpty) {
      _selectedDept = prov.departments.first;
    }

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: issue form
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _IssueForm(
                      nameController: _nameController,
                      selectedDept: _selectedDept,
                      departments: prov.departments,
                      onDeptChanged: (d) => setState(() => _selectedDept = d),
                      onIssue: () => _issueToken(prov),
                      onAddDept: () => _showAddDeptDialog(prov),
                      nextToken: _selectedDept != null
                          ? prov.nextTokenPreview(_selectedDept!)
                          : '---',
                    ),
                    if (_lastIssued != null) ...[
                      const SizedBox(height: 16),
                      _TokenSlip(token: _lastIssued!),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 20),
              // Right: stats
              Expanded(
                flex: 3,
                child: _QueueStats(prov: prov),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(child: _RecentTokensTable(prov: prov)),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}';
    return Row(
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Reception Desk',
              style: GoogleFonts.dmSans(
                  fontSize: 24, fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D1B2A))),
          Text('Issue tokens to patients  •  $dateStr',
              style: GoogleFonts.dmSans(
                  fontSize: 13, color: Colors.grey.shade500)),
        ]),
      ],
    );
  }
}

// ── Issue Form ────────────────────────────────────────────────────────────────

class _IssueForm extends StatelessWidget {
  final TextEditingController nameController;
  final Department? selectedDept;
  final List<Department> departments;
  final ValueChanged<Department> onDeptChanged;
  final VoidCallback onIssue;
  final VoidCallback onAddDept;
  final String nextToken;

  const _IssueForm({
    required this.nameController,
    required this.selectedDept,
    required this.departments,
    required this.onDeptChanged,
    required this.onIssue,
    required this.onAddDept,
    required this.nextToken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New Token',
              style: GoogleFonts.dmSans(
                  fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),

          // Patient name field
          Text('Patient Name',
              style: GoogleFonts.dmSans(
                  fontSize: 12, fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          TextField(
            controller: nameController,
            onSubmitted: (_) => onIssue(),
            style: GoogleFonts.dmSans(fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Enter full name',
              hintStyle: GoogleFonts.dmSans(color: Colors.grey.shade400),
              filled: true,
              fillColor: const Color(0xFFF7F9FC),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                      color: Color(0xFF0A5C7A), width: 1.5)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              prefixIcon: const Icon(Icons.person_outline_rounded,
                  size: 18, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 18),

          // Department selector header
          Row(
            children: [
              Text('Department',
                  style: GoogleFonts.dmSans(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600)),
              const Spacer(),
              // Add new department button
              InkWell(
                onTap: onAddDept,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1FB),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded,
                          size: 14, color: Color(0xFF185FA5)),
                      const SizedBox(width: 4),
                      Text('New Dept',
                          style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF185FA5))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Dynamic department chips — wraps onto multiple rows
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: departments.map((dept) {
              final selected = dept == selectedDept;
              return _DeptChip(
                dept: dept,
                selected: selected,
                onTap: () => onDeptChanged(dept),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Next token preview + issue button
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text('Next token',
                        style: GoogleFonts.dmSans(
                            fontSize: 10, color: Colors.grey.shade500)),
                    Text(nextToken,
                        style: GoogleFonts.dmMono(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0A5C7A))),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: onIssue,
                    icon: const Icon(Icons.add_circle_outline_rounded,
                        size: 18),
                    label: Text('Issue Token',
                        style: GoogleFonts.dmSans(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0A5C7A),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Department chip ───────────────────────────────────────────────────────────

class _DeptChip extends StatelessWidget {
  final Department dept;
  final bool selected;
  final VoidCallback onTap;

  const _DeptChip({
    required this.dept,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);
    final light  = DeptColors.light(dept);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? light : const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : Colors.grey.shade200,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(dept.prefix,
                style: GoogleFonts.dmMono(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: selected ? accent : Colors.grey.shade400)),
            const SizedBox(width: 6),
            Text(dept.label,
                style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? accent : Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }
}

// ── Dialog input field ────────────────────────────────────────────────────────

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? Function(String?)? validator;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  const _DialogField({
    required this.controller,
    required this.label,
    required this.hint,
    this.validator,
    this.maxLength,
    this.textCapitalization = TextCapitalization.words,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLength: maxLength,
          textCapitalization: textCapitalization,
          style: GoogleFonts.dmSans(fontSize: 14),
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                GoogleFonts.dmSans(fontSize: 13, color: Colors.grey.shade400),
            counterText: '',
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFF0A5C7A), width: 1.5)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Colors.redAccent, width: 1.5)),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Colors.redAccent, width: 1.5)),
          ),
        ),
      ],
    );
  }
}

// ── Token slip ────────────────────────────────────────────────────────────────

class _TokenSlip extends StatelessWidget {
  final TokenEntry token;
  const _TokenSlip({required this.token});

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(token.department);
    final light  = DeptColors.light(token.department);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(color: accent.withOpacity(0.08),
              blurRadius: 16, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 70, height: 70,
            decoration: BoxDecoration(
              color: light,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(token.tokenNumber,
                  style: GoogleFonts.dmMono(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: accent)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Colors.green, size: 16),
                  const SizedBox(width: 6),
                  Text('Token Issued!',
                      style: GoogleFonts.dmSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.green)),
                ]),
                const SizedBox(height: 4),
                Text(token.patientName,
                    style: GoogleFonts.dmSans(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                Text(token.department.fullName,
                    style: GoogleFonts.dmSans(
                        fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Queue stats sidebar ───────────────────────────────────────────────────────

class _QueueStats extends StatelessWidget {
  final TokenProvider prov;
  const _QueueStats({required this.prov});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Total waiting card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A5C7A),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.people_rounded,
                  color: Colors.white70, size: 24),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total Waiting',
                    style: GoogleFonts.dmSans(
                        fontSize: 11, color: Colors.white70)),
                Text('${prov.totalWaiting()}',
                    style: GoogleFonts.dmSans(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // One card per department — dynamic
        ...prov.departments.map((dept) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _DeptStatCard(dept: dept, prov: prov),
        )),
      ],
    );
  }
}

class _DeptStatCard extends StatelessWidget {
  final Department dept;
  final TokenProvider prov;
  const _DeptStatCard({required this.dept, required this.prov});

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);
    final light  = DeptColors.light(dept);
    final waiting = prov.waitingCount(dept);
    final called  = prov.currentCalled(dept);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: light, borderRadius: BorderRadius.circular(8)),
            child: Center(
              child: Text(dept.prefix,
                  style: GoogleFonts.dmMono(
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontSize: 14)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dept.label,
                      style: GoogleFonts.dmSans(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  if (called != null)
                    Text('Now: ${called.tokenNumber}',
                        style: GoogleFonts.dmSans(
                            fontSize: 11, color: Colors.green.shade700)),
                ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$waiting',
                style: GoogleFonts.dmSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: accent)),
            Text('waiting',
                style: GoogleFonts.dmSans(
                    fontSize: 10, color: Colors.grey.shade400)),
          ]),
        ],
      ),
    );
  }
}

// ── Recent tokens table ───────────────────────────────────────────────────────

class _RecentTokensTable extends StatelessWidget {
  final TokenProvider prov;
  const _RecentTokensTable({required this.prov});

  @override
  Widget build(BuildContext context) {
    final tokens = prov.allTokens;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04),
              blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Text('All Tokens Today',
                    style: GoogleFonts.dmSans(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('${tokens.length} issued',
                    style: GoogleFonts.dmSans(
                        fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          const Divider(height: 1),
          if (tokens.isEmpty)
            Expanded(
              child: Center(
                child: Text('No tokens yet',
                    style: GoogleFonts.dmSans(color: Colors.grey.shade400)),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: tokens.length,
                separatorBuilder: (_, __) => const Divider(
                    height: 1, indent: 20, endIndent: 20),
                itemBuilder: (_, i) =>
                    _TokenRow(token: tokens[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _TokenRow extends StatelessWidget {
  final TokenEntry token;
  const _TokenRow({required this.token});

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(token.department);
    final light  = DeptColors.light(token.department);
    final time =
        '${token.issuedAt.hour.toString().padLeft(2, '0')}:'
        '${token.issuedAt.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: light, borderRadius: BorderRadius.circular(6)),
            child: Text(token.tokenNumber,
                style: GoogleFonts.dmMono(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: accent)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(token.patientName,
                style: GoogleFonts.dmSans(
                    fontSize: 14, fontWeight: FontWeight.w500)),
          ),
          Text(token.department.label,
              style: GoogleFonts.dmSans(
                  fontSize: 12, color: Colors.grey.shade500)),
          const SizedBox(width: 16),
          _StatusPill(status: token.status),
          const SizedBox(width: 12),
          Text(time,
              style: GoogleFonts.dmSans(
                  fontSize: 11, color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final TokenStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    late Color bg, fg;
    late String label;
    switch (status) {
      case TokenStatus.waiting:
        bg = const Color(0xFFFFF3CD); fg = const Color(0xFF856404); label = 'Waiting'; break;
      case TokenStatus.called:
        bg = const Color(0xFFD1ECF1); fg = const Color(0xFF0C5460); label = 'Called';  break;
      case TokenStatus.done:
        bg = const Color(0xFFD4EDDA); fg = const Color(0xFF155724); label = 'Done';    break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(label,
          style: GoogleFonts.dmSans(
              fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}
