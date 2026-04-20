// lib/screens/doctor_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/token_model.dart';
import '../providers/token_provider.dart';
import 'package:flutter/gestures.dart';

class DoctorScreen extends StatefulWidget {
  const DoctorScreen({super.key});

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {
  // Active tab is now a Department object, not an enum value.
  // Starts null and is set to the first available department on first build.
  Department? _activeDept;

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TokenProvider>();

    // If no tab selected yet, or the selected dept was somehow removed,
    // fall back to the first department in the list.
    if (_activeDept == null || !prov.departments.contains(_activeDept)) {
      _activeDept = prov.departments.isNotEmpty ? prov.departments.first : null;
    }

    // Guard: nothing to show if no departments exist yet
    if (_activeDept == null) {
      return Center(
        child: Text('No departments yet. Add one from Reception.',
            style: GoogleFonts.dmSans(color: Colors.grey.shade400)),
      );
    }

    final waiting = prov.waitingTokens(_activeDept!);
    final called = prov.currentCalled(_activeDept!);

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Doctor Monitor',
                  style: GoogleFonts.dmSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0D1B2A))),
              Text('Manage patient queue and call tokens',
                  style: GoogleFonts.dmSans(
                      fontSize: 13, color: Colors.grey.shade500)),
            ]),
          ]),
          const SizedBox(height: 20),

          // ── Department summary cards (horizontal scroll) ────────────
          _HorizontalDeptScroller(
            departments: prov.departments,
            activeDept: _activeDept,
            prov: prov,
            onDeptSelected: (dept) => setState(() => _activeDept = dept),
          ),
          const SizedBox(height: 20),

          // ── Main area ──────────────────────────────────────────────
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: currently called + call next
                Expanded(
                  flex: 4,
                  child: Column(children: [
                    _CurrentCallPanel(
                        dept: _activeDept!, called: called, prov: prov),
                    const SizedBox(height: 16),
                    _CallNextPanel(
                        dept: _activeDept!, prov: prov, waiting: waiting),
                  ]),
                ),
                const SizedBox(width: 20),
                // Right: waiting list
                Expanded(
                  flex: 6,
                  child: _WaitingQueuePanel(
                      dept: _activeDept!, tokens: waiting, prov: prov),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Dept Summary Card ─────────────────────────────────────────────────────────

class _DeptSummaryCard extends StatelessWidget {
  final Department dept;
  final TokenProvider prov;
  final bool isActive;
  final VoidCallback onTap;

  const _DeptSummaryCard({
    required this.dept,
    required this.prov,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // All colors come from DeptColors — no local switch needed
    final accent = DeptColors.accent(dept);
    final light = DeptColors.light(dept);

    final waiting = prov.waitingCount(dept);
    final called = prov.currentCalled(dept);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive ? accent : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? accent : Colors.grey.shade200,
            width: isActive ? 2 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                      color: accent.withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white.withOpacity(0.2) : light,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(dept.prefix,
                    style: GoogleFonts.dmMono(
                        fontWeight: FontWeight.w800,
                        color: isActive ? Colors.white : accent,
                        fontSize: 14)),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: called != null
                      ? (isActive ? Colors.greenAccent : Colors.green)
                      : (isActive ? Colors.white30 : Colors.grey.shade300),
                  shape: BoxShape.circle,
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(dept.label,
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isActive ? Colors.white : const Color(0xFF0D1B2A))),
            const SizedBox(height: 4),
            Text('$waiting waiting',
                style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: isActive ? Colors.white70 : Colors.grey.shade500)),
            if (called != null) ...[
              const SizedBox(height: 4),
              Text('Now: ${called.tokenNumber}',
                  style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isActive
                          ? Colors.greenAccent
                          : Colors.green.shade700)),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Currently Called Panel ────────────────────────────────────────────────────

class _CurrentCallPanel extends StatelessWidget {
  final Department dept;
  final TokenEntry? called;
  final TokenProvider prov;

  const _CurrentCallPanel({
    required this.dept,
    required this.called,
    required this.prov,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);
    final light = DeptColors.light(dept);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Currently Called',
                style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade600)),
            const Spacer(),
            if (called != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1ECF1),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('Active',
                    style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0C5460))),
              ),
          ]),
          const SizedBox(height: 12),
          if (called == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('No token called yet',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                      color: Colors.grey.shade400, fontSize: 14)),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: light,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withOpacity(0.2)),
              ),
              child: Row(children: [
                Text(called!.tokenNumber,
                    style: GoogleFonts.dmMono(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        height: 1)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(called!.patientName,
                          style: GoogleFonts.dmSans(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(dept.fullName,
                          style: GoogleFonts.dmSans(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => prov.markDone(called!.id),
                icon: const Icon(Icons.check_rounded, size: 16),
                label: Text('Mark as Done',
                    style: GoogleFonts.dmSans(fontSize: 13)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green.shade700,
                  side: BorderSide(color: Colors.green.shade200),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Call Next Panel ───────────────────────────────────────────────────────────

class _CallNextPanel extends StatelessWidget {
  final Department dept;
  final TokenProvider prov;
  final List<TokenEntry> waiting;

  const _CallNextPanel({
    required this.dept,
    required this.prov,
    required this.waiting,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);
    // The oldest waiting token is at the end of the list (inserted at index 0)
    final nextToken = waiting.isNotEmpty ? waiting.last : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Call Next Patient',
              style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600)),
          const SizedBox(height: 12),
          if (nextToken == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('No patients in queue',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                      color: Colors.grey.shade400, fontSize: 13)),
            )
          else ...[
            Row(children: [
              const Icon(Icons.arrow_forward_rounded,
                  size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text('Next up: ',
                  style: GoogleFonts.dmSans(
                      fontSize: 12, color: Colors.grey.shade500)),
              Text(nextToken.tokenNumber,
                  style: GoogleFonts.dmMono(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(nextToken.patientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                        fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ]),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: () => prov.callToken(nextToken.id),
                icon: const Icon(Icons.campaign_rounded, size: 18),
                label: Text('Call ${nextToken.tokenNumber}',
                    style: GoogleFonts.dmSans(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Waiting Queue Panel ───────────────────────────────────────────────────────

class _WaitingQueuePanel extends StatelessWidget {
  final Department dept;
  final List<TokenEntry> tokens;
  final TokenProvider prov;

  const _WaitingQueuePanel({
    required this.dept,
    required this.tokens,
    required this.prov,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DeptColors.accent(dept);
    final light = DeptColors.light(dept);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(children: [
              Text('Waiting Queue — ${dept.label}',
                  style: GoogleFonts.dmSans(
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: light,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('${tokens.length} waiting',
                    style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: accent)),
              ),
            ]),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          // Column headers
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(children: [
              SizedBox(
                  width: 80,
                  child: Text('Token',
                      style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade400))),
              Expanded(
                  child: Text('Patient Name',
                      style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade400))),
              SizedBox(
                  width: 60,
                  child: Text('Time',
                      style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade400))),
              const SizedBox(width: 120),
            ]),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          Expanded(
            child: tokens.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline_rounded,
                            size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        Text('No patients waiting',
                            style: GoogleFonts.dmSans(
                                color: Colors.grey.shade400, fontSize: 14)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: tokens.length,
                    separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: Colors.grey.shade50,
                        indent: 20,
                        endIndent: 20),
                    itemBuilder: (_, i) {
                      // Oldest token first (list is newest-first)
                      final t = tokens[tokens.length - 1 - i];
                      final isNext = i == tokens.length - 1;
                      return _WaitingRow(
                        token: t,
                        isNext: isNext,
                        position: i + 1,
                        accent: accent,
                        light: light,
                        onCall: () => prov.callToken(t.id),
                        onDone: () => prov.markDone(t.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Waiting row ───────────────────────────────────────────────────────────────

class _WaitingRow extends StatelessWidget {
  final TokenEntry token;
  final bool isNext;
  final int position;
  final Color accent, light;
  final VoidCallback onCall;
  final VoidCallback onDone;

  const _WaitingRow({
    required this.token,
    required this.isNext,
    required this.position,
    required this.accent,
    required this.light,
    required this.onCall,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final time = '${token.issuedAt.hour.toString().padLeft(2, '0')}:'
        '${token.issuedAt.minute.toString().padLeft(2, '0')}';

    return Container(
      color: isNext ? accent.withOpacity(0.03) : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(children: [
        // Position badge + token number
        SizedBox(
          width: 80,
          child: Row(children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isNext ? accent : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text('$position',
                    style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isNext ? Colors.white : Colors.grey.shade500)),
              ),
            ),
            const SizedBox(width: 8),
            Text(token.tokenNumber,
                style: GoogleFonts.dmMono(
                    fontSize: 14, fontWeight: FontWeight.w700, color: accent)),
          ]),
        ),
        // Patient name + NEXT badge
        Expanded(
          child: Row(children: [
            Text(token.patientName,
                style: GoogleFonts.dmSans(
                    fontSize: 14, fontWeight: FontWeight.w500)),
            if (isNext) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: light,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text('NEXT',
                    style: GoogleFonts.dmSans(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: accent)),
              ),
            ],
          ]),
        ),
        // Issue time
        SizedBox(
          width: 60,
          child: Text(time,
              style: GoogleFonts.dmSans(
                  fontSize: 11, color: Colors.grey.shade400)),
        ),
        // Action buttons
        SizedBox(
          width: 120,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ActionBtn(
                label: 'Call',
                icon: Icons.campaign_rounded,
                color: accent,
                bgColor: light,
                onTap: onCall,
              ),
              const SizedBox(width: 6),
              _ActionBtn(
                label: 'Done',
                icon: Icons.check_rounded,
                color: Colors.green.shade700,
                bgColor: Colors.green.shade50,
                onTap: onDone,
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Desktop-compatible horizontal department scroller ─────────────────────────
// On desktop, SingleChildScrollView with Axis.horizontal does not respond to
// mouse wheel or trackpad by default. This widget wraps the scroller with:
//   1. ScrollController — gives us programmatic control of scroll position
//   2. Listener (onPointerSignal) — captures mouse wheel events and translates
//      them into horizontal scroll, since desktop sends vertical wheel signals
//      even when the scroll view is horizontal
//   3. PointerDeviceKind.all in ScrollBehavior — enables drag-to-scroll with
//      mouse (not just touch), which is needed on desktop

class _HorizontalDeptScroller extends StatefulWidget {
  final List<Department> departments;
  final Department? activeDept;
  final TokenProvider prov;
  final ValueChanged<Department> onDeptSelected;

  const _HorizontalDeptScroller({
    required this.departments,
    required this.activeDept,
    required this.prov,
    required this.onDeptSelected,
  });

  @override
  State<_HorizontalDeptScroller> createState() =>
      _HorizontalDeptScrollerState();
}

class _HorizontalDeptScrollerState extends State<_HorizontalDeptScroller> {
  // ScrollController lets us manually move the scroll position in response
  // to pointer events captured by the Listener below
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    // Always dispose controllers to avoid memory leaks
    _scrollController.dispose();
    super.dispose();
  }

  // Translates a mouse wheel vertical scroll event into horizontal movement.
  // PointerScrollEvent carries scrollDelta — a 2D vector of how much the
  // wheel moved. On a standard mouse wheel, only dy (vertical) is non-zero.
  // We map that dy directly to horizontal scroll offset.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final newOffset = (_scrollController.offset + event.scrollDelta.dy)
          .clamp(0.0, _scrollController.position.maxScrollExtent);
      _scrollController.jumpTo(newOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // Listener intercepts low-level pointer events before they bubble up.
      // onPointerSignal fires for mouse wheel and trackpad scroll gestures.
      onPointerSignal: _onPointerSignal,
      child: ScrollConfiguration(
        // ScrollBehavior controls which input devices can trigger scrolling.
        // By default Flutter only enables touch on most platforms.
        // Overriding dragDevices to include mouse enables click-drag scrolling
        // on desktop — the user can click and drag the row left/right.
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: SingleChildScrollView(
          controller: _scrollController, // connect our controller
          scrollDirection: Axis.horizontal,
          child: Row(
            children: widget.departments.map((dept) {
              final isLast = dept == widget.departments.last;
              return Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 12),
                child: SizedBox(
                  width: (MediaQuery.of(context).size.width -
                          56 -
                          220 -
                          (12.0 * (widget.departments.length - 1))) /
                      widget.departments.length.clamp(1, 3),
                  //width: 180,
                  child: _DeptSummaryCard(
                    dept: dept,
                    prov: widget.prov,
                    isActive: dept == widget.activeDept,
                    onTap: () => widget.onDeptSelected(dept),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ── Action button ─────────────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color, bgColor;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: GoogleFonts.dmSans(
                    fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}
