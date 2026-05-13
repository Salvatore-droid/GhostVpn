import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';
import '../widgets/ip_card.dart';
import '../widgets/stats_row.dart';
import '../widgets/pulse_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnService>(
      builder: (context, vpn, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF080C14),
          body: Stack(
            children: [
              // Background glow
              Positioned(
                top: -100,
                left: MediaQuery.of(context).size.width / 2 - 200,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  width: 400,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        vpn.isConnected
                            ? const Color(0xFF00F5A0).withOpacity(0.12)
                            : const Color(0xFF00D9F5).withOpacity(0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _Header(vpn: vpn),
                      const SizedBox(height: 32),
                      PulseButton(vpn: vpn),
                      const SizedBox(height: 12),
                      _StatusLabel(vpn: vpn),
                      const SizedBox(height: 28),
                      if (vpn.isConnected) ...[
                        StatsRow(vpn: vpn),
                        const SizedBox(height: 20),
                        _NewIdentityButton(vpn: vpn),
                        const SizedBox(height: 20),
                      ],
                      IpCard(
                        label: 'YOUR REAL IP',
                        info: vpn.realIp,
                        accent: const Color(0xFFFF4B6E),
                        icon: Icons.location_on,
                      ),
                      const SizedBox(height: 12),
                      IpCard(
                        label: 'MASKED IP (VIA TOR)',
                        info: vpn.isConnected ? vpn.vpnIp : null,
                        accent: const Color(0xFF00F5A0),
                        icon: Icons.shield,
                        placeholder: 'Connect to reveal masked identity',
                      ),
                      const SizedBox(height: 20),
                      _HowItWorks(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final VpnService vpn;
  const _Header({required this.vpn});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('GHOST',
                style: GoogleFonts.spaceMono(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF00F5A0),
                  letterSpacing: 4,
                )),
            Text('VPN',
                style: GoogleFonts.spaceMono(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 4,
                  height: 0.8,
                )),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: vpn.isConnected
                ? const Color(0xFF00F5A0).withOpacity(0.1)
                : const Color(0xFFFF4B6E).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: vpn.isConnected
                  ? const Color(0xFF00F5A0).withOpacity(0.3)
                  : const Color(0xFFFF4B6E).withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: vpn.isConnected
                      ? const Color(0xFF00F5A0)
                      : const Color(0xFFFF4B6E),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                vpn.isConnected ? 'PROTECTED' : 'EXPOSED',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: vpn.isConnected
                      ? const Color(0xFF00F5A0)
                      : const Color(0xFFFF4B6E),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final VpnService vpn;
  const _StatusLabel({required this.vpn});

  String get _label {
    switch (vpn.status) {
      case VpnStatus.connecting:
        return 'Routing through Tor network...';
      case VpnStatus.connected:
        return 'Identity masked · ${vpn.vpnIp.country.isNotEmpty ? vpn.vpnIp.country : "Tor Exit Node"}';
      case VpnStatus.disconnecting:
        return 'Disconnecting...';
      case VpnStatus.error:
        return 'Connection failed — check settings';
      default:
        return 'Tap to hide your identity';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: vpn.status == VpnStatus.error
            ? const Color(0xFFFF4B6E)
            : Colors.white.withOpacity(0.5),
        fontSize: 13,
      ),
    );
  }
}

class _NewIdentityButton extends StatelessWidget {
  final VpnService vpn;
  const _NewIdentityButton({required this.vpn});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: vpn.newIdentity,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF00D9F5).withOpacity(0.4)),
          color: const Color(0xFF00D9F5).withOpacity(0.05),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.shuffle, color: Color(0xFF00D9F5), size: 18),
            const SizedBox(width: 8),
            Text(
              'NEW IDENTITY',
              style: GoogleFonts.spaceMono(
                color: const Color(0xFF00D9F5),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1923),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1A2840)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HOW IT WORKS',
              style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: const Color(0xFF4A6080),
                  letterSpacing: 2)),
          const SizedBox(height: 12),
          _Step(n: '1', text: 'Your traffic enters an encrypted Tor circuit'),
          _Step(n: '2', text: 'Routed through 3 relays across different countries'),
          _Step(n: '3', text: 'Exits from a node in a different continent'),
          _Step(n: '4', text: 'Websites see the exit node IP, not yours'),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String n, text;
  const _Step({required this.n, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00F5A0).withOpacity(0.1),
              border: Border.all(color: const Color(0xFF00F5A0).withOpacity(0.3)),
            ),
            child: Center(
              child: Text(n,
                  style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: const Color(0xFF00F5A0),
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6), fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
