// lib/screens/patient_display_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/token_model.dart';
import '../providers/token_provider.dart';

class PatientDisplayScreen extends StatefulWidget {
  const PatientDisplayScreen({super.key});

  @override
  State<PatientDisplayScreen> createState() => _PatientDisplayScreenState();
}

class _PatientDisplayScreenState extends State<PatientDisplayScreen> {
  late Timer _clockTimer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1),
        (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TokenProvider>();
    final h = _now.hour.toString().padLeft(2, '0');
    final m = _now.minute.toString().padLeft(2, '0');
    final s = _now.second.toString().padLeft(2, '0');

    return Container(
      color: const Color(0xFF040F1A),
      child: Column(
        children: [
          // ── Top bar ──────────────────────────────────────────────────
          _TopBar(timeStr: '$h:$m:$s', date: _now),

          // ── Now Serving panels — one per department ───────────────
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: prov.departments.isEmpty
                  ? Center(
                      child: Text('No departments configured yet.',
                          style: GoogleFonts.dmSans(
                              color: Colors.white24, fontSize: 14)),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: prov.departments.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final dept = prov.departments[i];
                        return SizedBox(
                          // Each panel shares equal horizontal space
                          width: (MediaQuery.of(context).size.width -
                                  220 - // sidebar width
                                  40 - // horizontal padding
                                  12.0 * (prov.departments.length - 1)) /
                              prov.departments.length.clamp(1, 99),
                          child: _NowServingPanel(
                            dept: dept,
                            called: prov.currentCalled(dept),
                          ),
                        );
                      },
                    ),
            ),
          ),

          // ── Waiting list panels — one per department ──────────────
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: prov.departments.isEmpty
                  ? const SizedBox()
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: prov.departments.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final dept = prov.departments[i];
                        return SizedBox(
                          width: (MediaQuery.of(context).size.width -
                                  220 -
                                  40 -
                                  12.0 * (prov.departments.length - 1)) /
                              prov.departments.length.clamp(1, 99),
                          child: _WaitingListPanel(
                            dept: dept,
                            tokens: prov.waitingTokens(dept),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final String timeStr;
  final DateTime date;

  const _TopBar({required this.timeStr, required this.date});

  @override
  Widget build(BuildContext context) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = days[date.weekday - 1];
    final dateStr = '$day, ${date.day} ${months[date.month - 1]} ${date.year}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF071828),
        border:
            Border(bottom: BorderSide(color: Colors.white.withOpacity(0.07))),
      ),
      child: Row(children: [
        // Logo
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0A5C7A),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.local_hospital_rounded,
              color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MediQueue Hospital',
              style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          Text('Token Display Board',
              style: GoogleFonts.dmSans(color: Colors.white30, fontSize: 11)),
        ]),
        const Spacer(),
        Text(dateStr,
            style: GoogleFonts.dmSans(color: Colors.white38, fontSize: 13)),
        const SizedBox(width: 28),
        // Live clock
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0A3D55),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(timeStr,
              style: GoogleFonts.dmMono(
                  color: const Color(0xFF4DC8EE),
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2)),
        ),
      ]),
    );
  }
}

// ── Now Serving Panel ─────────────────────────────────────────────────────────

class _NowServingPanel extends StatelessWidget {
  final Department dept;
  final TokenEntry? called;

  const _NowServingPanel({required this.dept, required this.called});

  @override
  Widget build(BuildContext context) {
    // Derive display colors entirely from DeptColors
    final accent = DeptColors.accent(dept);

    // Dark background: tint the deep navy with a hint of the dept accent
    final bg =
        Color.alphaBlend(accent.withOpacity(0.07), const Color(0xFF071828));

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.25), width: 1.5),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dept label + active indicator
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: accent.withOpacity(0.3)),
              ),
              child: Text(dept.label,
                  style: GoogleFonts.dmSans(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
            const Spacer(),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: called != null
                    ? const Color(0xFF4CAF50)
                    : Colors.grey.shade600,
                shape: BoxShape.circle,
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text('Now Serving',
              style: GoogleFonts.dmSans(color: Colors.white30, fontSize: 12)),
          const Spacer(),
          // Big token number
          if (called != null) ...[
            Text(called!.tokenNumber,
                style: GoogleFonts.dmMono(
                    color: accent,
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    height: 1)),
            const SizedBox(height: 8),
            Text(called!.patientName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(dept.fullName,
                style: GoogleFonts.dmSans(color: Colors.white30, fontSize: 12)),
          ] else ...[
            Text('- - -',
                style: GoogleFonts.dmMono(
                    color: Colors.white12,
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    height: 1)),
            const SizedBox(height: 8),
            Text('Waiting for call',
                style: GoogleFonts.dmSans(color: Colors.white24, fontSize: 18)),
          ],
          const Spacer(),
        ],
      ),
    );
  }
}

// ── Waiting List Panel ────────────────────────────────────────────────────────

class _WaitingListPanel extends StatelessWidget {
  final Department dept;
  final List<TokenEntry> tokens;

  const _WaitingListPanel({required this.dept, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF071828),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              Text('Waiting Queue',
                  style: GoogleFonts.dmSans(
                      color: Colors.white54,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('${tokens.length}',
                    style: GoogleFonts.dmSans(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          Divider(height: 1, color: Colors.white.withOpacity(0.06)),
          Expanded(
            child: tokens.isEmpty
                ? Center(
                    child: Text('Queue empty',
                        style: GoogleFonts.dmSans(
                            color: Colors.white12, fontSize: 13)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: tokens.length > 8 ? 8 : tokens.length,
                    itemBuilder: (_, i) {
                      final t = tokens[i];
                      final isNext = i == 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: isNext
                                ? accent.withOpacity(0.12)
                                : Colors.white.withOpacity(0.03),
                            borderRadius: BorderRadius.circular(8),
                            border: isNext
                                ? Border.all(color: accent.withOpacity(0.3))
                                : null,
                          ),
                          child: Row(children: [
                            Text(t.tokenNumber,
                                style: GoogleFonts.dmMono(
                                    color: isNext ? accent : Colors.white38,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(t.patientName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                      color: isNext
                                          ? Colors.white70
                                          : Colors.white30,
                                      fontSize: 13)),
                            ),
                            if (isNext)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: accent.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text('NEXT',
                                    style: GoogleFonts.dmSans(
                                        color: accent,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800)),
                              ),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
          if (tokens.length > 8)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('+${tokens.length - 8} more',
                  style:
                      GoogleFonts.dmSans(color: Colors.white24, fontSize: 11)),
            ),
        ],
      ),
    );
  }
}
