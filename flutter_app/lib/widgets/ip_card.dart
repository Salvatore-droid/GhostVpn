import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';

class IpCard extends StatelessWidget {
  final String label;
  final IpInfo? info;
  final Color accent;
  final IconData icon;
  final String? placeholder;

  const IpCard({
    super.key,
    required this.label,
    required this.info,
    required this.accent,
    required this.icon,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    final hasData = info != null && info!.ip.isNotEmpty && info!.ip != '---.---.---.---';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1923),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasData ? accent.withOpacity(0.25) : const Color(0xFF1A2840),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 14),
              const SizedBox(width: 6),
              Text(label,
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    color: accent.withOpacity(0.8),
                    letterSpacing: 2,
                  )),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasData)
            Text(
              placeholder ?? 'Fetching...',
              style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13),
            )
          else ...[
            Text(
              info!.ip,
              style: GoogleFonts.spaceMono(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (info!.country.isNotEmpty) ...[
                  _Chip(info!.country, accent),
                  const SizedBox(width: 6),
                ],
                if (info!.city.isNotEmpty) ...[
                  _Chip(info!.city, accent.withOpacity(0.6)),
                  const SizedBox(width: 6),
                ],
              ],
            ),
            if (info!.isp.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                info!.isp,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.35),
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color color;
  const _Chip(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(text,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
