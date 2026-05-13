import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';

class StatsRow extends StatelessWidget {
  final VpnService vpn;
  const StatsRow({super.key, required this.vpn});

  String _formatUptime(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Stat(label: 'UPTIME', value: _formatUptime(vpn.uptime)),
        const SizedBox(width: 10),
        _Stat(label: 'PROTOCOL', value: 'TOR'),
        const SizedBox(width: 10),
        _Stat(label: 'RELAYS', value: '3'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1923),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1A2840)),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.spaceMono(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF00F5A0),
                )),
            const SizedBox(height: 4),
            Text(label,
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  color: const Color(0xFF4A6080),
                  letterSpacing: 1.5,
                )),
          ],
        ),
      ),
    );
  }
}
