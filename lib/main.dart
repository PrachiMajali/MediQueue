// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/token_provider.dart';
import 'screens/reception_screen.dart';
import 'screens/patient_display_screen.dart';
import 'screens/doctor_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => TokenProvider(),
      child: const HospitalApp(),
    ),
  );
}

class HospitalApp extends StatelessWidget {
  const HospitalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hospital Token System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0A5C7A),
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.dmSansTextTheme(),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}

// ── Shell with 3 view tabs ─────────────────────────────────────────────────

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<({String label, IconData icon, String desc})> _tabs = [
    (
      label: 'Reception',
      icon: Icons.edit_note_rounded,
      desc: 'Issue tokens to patients'
    ),
    (
      label: 'Patient Display',
      icon: Icons.tv_rounded,
      desc: 'Waiting room display board'
    ),
    (
      label: 'Doctor Monitor',
      icon: Icons.medical_services_rounded,
      desc: 'Doctor queue management'
    ),
  ];

  final List<Widget> _screens = const [
    ReceptionScreen(),
    PatientDisplayScreen(),
    DoctorScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────────────────
          _Sidebar(
            selectedIndex: _selectedIndex,
            tabs: _tabs,
            onSelect: (i) => setState(() => _selectedIndex = i),
          ),
          // ── Main content ─────────────────────────────────────────────────
          Expanded(child: _screens[_selectedIndex]),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final int selectedIndex;
  final List<({String label, IconData icon, String desc})> tabs;
  final void Function(int) onSelect;

  const _Sidebar({
    required this.selectedIndex,
    required this.tabs,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: const Color(0xFF062035),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo area
          Container(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A8FBB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.local_hospital_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(height: 14),
                Text('MediQueue',
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    )),
                Text('Token Management System',
                    style: GoogleFonts.dmSans(
                      color: Colors.white38,
                      fontSize: 11,
                    )),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(color: Colors.white10, height: 1),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('VIEWS',
                style: GoogleFonts.dmSans(
                  color: Colors.white24,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                )),
          ),
          const SizedBox(height: 8),
          ...List.generate(tabs.length, (i) {
            final tab = tabs[i];
            final selected = i == selectedIndex;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF1A8FBB).withOpacity(0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF1A8FBB).withOpacity(0.4)
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(tab.icon,
                          color: selected
                              ? const Color(0xFF4DC8EE)
                              : Colors.white38,
                          size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(tab.label,
                            style: GoogleFonts.dmSans(
                              color: selected ? Colors.white : Colors.white54,
                              fontSize: 13,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          // Reset button
          Padding(
            padding: const EdgeInsets.all(12),
            child: Consumer<TokenProvider>(
              builder: (ctx, prov, _) => InkWell(
                onTap: () => _confirmReset(ctx, prov),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.restart_alt_rounded,
                          color: Colors.white30, size: 16),
                      const SizedBox(width: 8),
                      Text('Reset Day',
                          style: GoogleFonts.dmSans(
                              color: Colors.white30, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, TokenProvider prov) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset all tokens?'),
        content: const Text('This clears all queues and counters for the day.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              prov.resetAll();
              Navigator.pop(ctx);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}
