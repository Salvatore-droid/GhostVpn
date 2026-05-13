import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';

class PulseButton extends StatefulWidget {
  final VpnService vpn;
  const PulseButton({super.key, required this.vpn});

  @override
  State<PulseButton> createState() => _PulseButtonState();
}

class _PulseButtonState extends State<PulseButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 1.0, end: 1.18).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vpn = widget.vpn;
    final isLoading = vpn.status == VpnStatus.connecting ||
        vpn.status == VpnStatus.disconnecting;

    Color ringColor;
    Color coreColor;
    Color iconColor;
    IconData icon;
    String label;

    switch (vpn.status) {
      case VpnStatus.connected:
        ringColor = const Color(0xFF00F5A0);
        coreColor = const Color(0xFF00F5A0).withOpacity(0.15);
        iconColor = const Color(0xFF00F5A0);
        icon = Icons.shield;
        label = 'TAP TO DISCONNECT';
        break;
      case VpnStatus.connecting:
        ringColor = const Color(0xFF00D9F5);
        coreColor = const Color(0xFF00D9F5).withOpacity(0.1);
        iconColor = const Color(0xFF00D9F5);
        icon = Icons.hourglass_top;
        label = 'CONNECTING...';
        break;
      case VpnStatus.error:
        ringColor = const Color(0xFFFF4B6E);
        coreColor = const Color(0xFFFF4B6E).withOpacity(0.1);
        iconColor = const Color(0xFFFF4B6E);
        icon = Icons.error_outline;
        label = 'TAP TO RETRY';
        break;
      default:
        ringColor = const Color(0xFF1A2840);
        coreColor = const Color(0xFF0F1923);
        iconColor = Colors.white.withOpacity(0.4);
        icon = Icons.power_settings_new;
        label = 'TAP TO CONNECT';
    }

    return Column(
      children: [
        GestureDetector(
          onTap: isLoading
              ? null
              : () {
                  if (vpn.isConnected) {
                    vpn.disconnect();
                  } else {
                    vpn.connect();
                  }
                },
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final scale =
                  vpn.isConnected ? _pulse.value : 1.0;
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer ring pulse
                AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: ringColor.withOpacity(0.15), width: 1),
                  ),
                ),
                // Middle ring
                AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  width: 138,
                  height: 138,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: ringColor.withOpacity(0.3), width: 1.5),
                  ),
                ),
                // Core button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: coreColor,
                    border: Border.all(color: ringColor, width: 2),
                    boxShadow: vpn.isConnected
                        ? [
                            BoxShadow(
                              color: ringColor.withOpacity(0.3),
                              blurRadius: 24,
                              spreadRadius: 4,
                            )
                          ]
                        : [],
                  ),
                  child: isLoading
                      ? Padding(
                          padding: const EdgeInsets.all(36),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ringColor,
                          ),
                        )
                      : Icon(icon, color: iconColor, size: 44),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          label,
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            color: ringColor.withOpacity(0.8),
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}
