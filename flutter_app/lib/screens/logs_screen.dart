import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  Color _levelColor(String level) {
    switch (level) {
      case 'success': return const Color(0xFF00F5A0);
      case 'error':   return const Color(0xFFFF4B6E);
      case 'warn':    return const Color(0xFFFFB800);
      default:        return const Color(0xFF4A8080);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnService>(builder: (context, vpn, _) {
      return Scaffold(
        backgroundColor: const Color(0xFF080C14),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F1923),
          title: Text('LOGS', style: GoogleFonts.spaceMono(
              fontSize: 14, letterSpacing: 3, color: Colors.white)),
          actions: [
            IconButton(
              icon: const Icon(Icons.copy_all, color: Color(0xFF4A6080)),
              onPressed: () {
                final all = vpn.logs.map((l) =>
                    '[${l.time.hour.toString().padLeft(2,'0')}:${l.time.minute.toString().padLeft(2,'0')}:${l.time.second.toString().padLeft(2,'0')}] ${l.message}').join('\n');
                Clipboard.setData(ClipboardData(text: all));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logs copied')));
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFF4A6080)),
              onPressed: vpn.clearLogs,
            ),
          ],
        ),
        body: vpn.logs.isEmpty
            ? Center(
                child: Text('No logs yet',
                    style: TextStyle(color: Colors.white.withOpacity(0.3))),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: vpn.logs.length,
                itemBuilder: (context, i) {
                  final log = vpn.logs[i];
                  final t = log.time;
                  final ts =
                      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ts,
                            style: GoogleFonts.spaceMono(
                                fontSize: 10,
                                color: const Color(0xFF2A4060))),
                        const SizedBox(width: 10),
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _levelColor(log.level),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(log.message,
                              style: GoogleFonts.spaceMono(
                                  fontSize: 11,
                                  color: _levelColor(log.level).withOpacity(0.85),
                                  height: 1.5)),
                        ),
                      ],
                    ),
                  );
                },
              ),
      );
    });
  }
}
