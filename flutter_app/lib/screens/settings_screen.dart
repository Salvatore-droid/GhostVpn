import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/vpn_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _backendCtrl;
  late TextEditingController _proxyHostCtrl;
  late TextEditingController _proxyPortCtrl;
  bool _backendOk = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    final vpn = context.read<VpnService>();
    _backendCtrl = TextEditingController(text: vpn.backendUrl);
    _proxyHostCtrl = TextEditingController(text: vpn.customProxyHost);
    _proxyPortCtrl = TextEditingController(text: vpn.customProxyPort);
  }

  @override
  void dispose() {
    _backendCtrl.dispose();
    _proxyHostCtrl.dispose();
    _proxyPortCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkBackend(VpnService vpn) async {
    setState(() => _checking = true);
    final ok = await vpn.checkBackend();
    setState(() { _backendOk = ok; _checking = false; });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '✓ Backend reachable' : '✗ Cannot reach backend'),
        backgroundColor: ok ? const Color(0xFF00F5A0) : const Color(0xFFFF4B6E),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VpnService>(builder: (context, vpn, _) {
      return Scaffold(
        backgroundColor: const Color(0xFF080C14),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F1923),
          title: Text('SETTINGS', style: GoogleFonts.spaceMono(
              fontSize: 14, letterSpacing: 3, color: Colors.white)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section('BACKEND SERVER'),
            _Card(children: [
              _Field(
                label: 'Backend URL',
                hint: 'http://your-server-ip:7070',
                ctrl: _backendCtrl,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _ActionButton(
                    label: 'SAVE',
                    color: const Color(0xFF00F5A0),
                    onTap: () => vpn.saveSettings(backendUrl: _backendCtrl.text.trim()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    label: _checking ? 'CHECKING...' : 'TEST',
                    color: const Color(0xFF00D9F5),
                    onTap: _checking ? null : () => _checkBackend(vpn),
                  ),
                ),
              ]),
            ]),

            const SizedBox(height: 20),
            _Section('CONNECTION'),
            _Card(children: [
              _Toggle(
                label: 'Auto-connect on launch',
                value: vpn.autoConnect,
                onChanged: (v) => vpn.saveSettings(autoConnect: v),
              ),
            ]),

            const SizedBox(height: 20),
            _Section('ABOUT'),
            _Card(children: [
              _Info('App', 'GhostVPN v1.0.0'),
              _Info('Protocol', 'Tor SOCKS5'),
              _Info('Encryption', 'AES-256 / Tor Onion'),
              _Info('DNS', 'Tor internal resolver'),
              _Info('Logs Policy', 'No logs stored'),
            ]),

            const SizedBox(height: 20),
            _Section('SETUP INSTRUCTIONS'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1923),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1A2840)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InstStep('1', 'Deploy the backend on a VPS or your Linux machine'),
                  _InstStep('2', 'Run: ./scripts/install.sh'),
                  _InstStep('3', 'Enter your server IP above and tap Save'),
                  _InstStep('4', 'Tap Test to verify, then go to Protect tab'),
                  _InstStep('5', 'Tap the power button to connect through Tor'),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      );
    });
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(text, style: GoogleFonts.spaceMono(
        fontSize: 10, color: const Color(0xFF4A6080), letterSpacing: 2)),
  );
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF0F1923),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF1A2840)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
}

class _Field extends StatelessWidget {
  final String label, hint;
  final TextEditingController ctrl;
  const _Field({required this.label, required this.hint, required this.ctrl});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
      const SizedBox(height: 6),
      TextField(
        controller: ctrl,
        style: GoogleFonts.spaceMono(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12),
          filled: true,
          fillColor: const Color(0xFF080C14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF1A2840)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF1A2840)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF00F5A0)),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    ],
  );
}

class _Toggle extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.label, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
      Switch(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF00F5A0),
      ),
    ],
  );
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const _ActionButton({required this.label, required this.color, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Center(
        child: Text(label, style: GoogleFonts.spaceMono(
            color: color, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
      ),
    ),
  );
}

class _Info extends StatelessWidget {
  final String k, v;
  const _Info(this.k, this.v);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13)),
        Text(v, style: GoogleFonts.spaceMono(color: Colors.white.withOpacity(0.7), fontSize: 12)),
      ],
    ),
  );
}

class _InstStep extends StatelessWidget {
  final String n, text;
  const _InstStep(this.n, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$n. ', style: GoogleFonts.spaceMono(
            color: const Color(0xFF00F5A0), fontSize: 12, fontWeight: FontWeight.bold)),
        Expanded(
          child: Text(text, style: TextStyle(
              color: Colors.white.withOpacity(0.6), fontSize: 12, height: 1.5)),
        ),
      ],
    ),
  );
}
