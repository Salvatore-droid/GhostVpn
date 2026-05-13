import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum VpnStatus { disconnected, connecting, connected, disconnecting, error }

class IpInfo {
  final String ip;
  final String country;
  final String countryCode;
  final String city;
  final String region;
  final String isp;
  final double? lat;
  final double? lon;

  IpInfo({
    required this.ip,
    required this.country,
    required this.countryCode,
    required this.city,
    required this.region,
    required this.isp,
    this.lat,
    this.lon,
  });

  factory IpInfo.fromJson(Map<String, dynamic> j) => IpInfo(
        ip: j['query'] ?? j['ip'] ?? '',
        country: j['country'] ?? '',
        countryCode: j['countryCode'] ?? '',
        city: j['city'] ?? '',
        region: j['regionName'] ?? j['region'] ?? '',
        isp: j['isp'] ?? j['org'] ?? '',
        lat: (j['lat'] as num?)?.toDouble(),
        lon: (j['lon'] as num?)?.toDouble(),
      );

  factory IpInfo.empty() => IpInfo(
      ip: '---.---.---.---',
      country: 'Unknown',
      countryCode: '',
      city: '',
      region: '',
      isp: '');
}

class LogEntry {
  final DateTime time;
  final String message;
  final String level; // info, success, error, warn
  LogEntry(this.message, {this.level = 'info'}) : time = DateTime.now();
}

class VpnService extends ChangeNotifier {
  VpnStatus _status = VpnStatus.disconnected;
  IpInfo _realIp = IpInfo.empty();
  IpInfo _vpnIp = IpInfo.empty();
  String _backendUrl = 'http://localhost:7070';
  final List<LogEntry> _logs = [];
  Timer? _statusTimer;
  int _bytesIn = 0;
  int _bytesOut = 0;
  DateTime? _connectedSince;
  bool _autoConnect = false;
  String _selectedMode = 'tor'; // tor | http | socks5
  String _customProxyHost = '';
  String _customProxyPort = '1080';

  VpnStatus get status => _status;
  IpInfo get realIp => _realIp;
  IpInfo get vpnIp => _vpnIp;
  List<LogEntry> get logs => List.unmodifiable(_logs);
  int get bytesIn => _bytesIn;
  int get bytesOut => _bytesOut;
  DateTime? get connectedSince => _connectedSince;
  bool get autoConnect => _autoConnect;
  String get selectedMode => _selectedMode;
  String get backendUrl => _backendUrl;
  String get customProxyHost => _customProxyHost;
  String get customProxyPort => _customProxyPort;
  bool get isConnected => _status == VpnStatus.connected;

  Duration get uptime {
    if (_connectedSince == null) return Duration.zero;
    return DateTime.now().difference(_connectedSince!);
  }

  VpnService() {
    _loadPrefs();
    _fetchRealIp();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _backendUrl = prefs.getString('backend_url') ?? 'http://localhost:7070';
    _autoConnect = prefs.getBool('auto_connect') ?? false;
    _selectedMode = prefs.getString('mode') ?? 'tor';
    _customProxyHost = prefs.getString('proxy_host') ?? '';
    _customProxyPort = prefs.getString('proxy_port') ?? '1080';
    notifyListeners();
    if (_autoConnect) connect();
  }

  Future<void> saveSettings({
    String? backendUrl,
    bool? autoConnect,
    String? mode,
    String? proxyHost,
    String? proxyPort,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (backendUrl != null) {
      _backendUrl = backendUrl;
      await prefs.setString('backend_url', backendUrl);
    }
    if (autoConnect != null) {
      _autoConnect = autoConnect;
      await prefs.setBool('auto_connect', autoConnect);
    }
    if (mode != null) {
      _selectedMode = mode;
      await prefs.setString('mode', mode);
    }
    if (proxyHost != null) {
      _customProxyHost = proxyHost;
      await prefs.setString('proxy_host', proxyHost);
    }
    if (proxyPort != null) {
      _customProxyPort = proxyPort;
      await prefs.setString('proxy_port', proxyPort);
    }
    notifyListeners();
  }

  void _log(String msg, {String level = 'info'}) {
    _logs.insert(0, LogEntry(msg, level: level));
    if (_logs.length > 200) _logs.removeLast();
    notifyListeners();
  }

  Future<void> _fetchRealIp() async {
    try {
      final res = await http
          .get(Uri.parse('http://ip-api.com/json'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        _realIp = IpInfo.fromJson(jsonDecode(res.body));
        _log('Real IP detected: ${_realIp.ip} (${_realIp.country})');
        notifyListeners();
      }
    } catch (e) {
      _log('Could not fetch real IP: $e', level: 'warn');
    }
  }

  Future<void> connect() async {
    if (_status == VpnStatus.connected || _status == VpnStatus.connecting) return;
    _status = VpnStatus.connecting;
    _log('Initiating connection...', level: 'info');
    notifyListeners();

    try {
      final res = await http
          .post(Uri.parse('$_backendUrl/api/connect'))
          .timeout(const Duration(seconds: 45));
      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['success'] == true) {
        _status = VpnStatus.connected;
        _connectedSince = DateTime.now();
        _log('Connected successfully!', level: 'success');
        await _fetchVpnIp();
        _startStatusPolling();
      } else {
        _status = VpnStatus.error;
        _log('Connection failed: ${body['error'] ?? 'unknown'}', level: 'error');
      }
    } catch (e) {
      _status = VpnStatus.error;
      _log('Backend unreachable: $e\nMake sure the GhostVPN backend is running.', level: 'error');
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    _status = VpnStatus.disconnecting;
    _log('Disconnecting...', level: 'info');
    notifyListeners();
    _statusTimer?.cancel();
    try {
      await http
          .post(Uri.parse('$_backendUrl/api/disconnect'))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
    _status = VpnStatus.disconnected;
    _vpnIp = IpInfo.empty();
    _connectedSince = null;
    _log('Disconnected.', level: 'info');
    notifyListeners();
  }

  Future<void> newIdentity() async {
    _log('Requesting new identity...', level: 'info');
    try {
      final res = await http
          .post(Uri.parse('$_backendUrl/api/newidentity'))
          .timeout(const Duration(seconds: 30));
      final body = jsonDecode(res.body);
      if (body['success'] == true) {
        await _fetchVpnIp();
        _log('New identity acquired: ${_vpnIp.ip} (${_vpnIp.country})', level: 'success');
      }
    } catch (e) {
      _log('New identity failed: $e', level: 'error');
    }
    notifyListeners();
  }

  Future<void> _fetchVpnIp() async {
    try {
      final res = await http
          .get(Uri.parse('$_backendUrl/api/status'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final data = body['data'];
        if (data != null && data['tor_ip'] != null) {
          _vpnIp = IpInfo(
            ip: data['tor_ip'] ?? '',
            country: data['country'] ?? '',
            countryCode: data['country_code'] ?? '',
            city: data['city'] ?? '',
            region: data['region'] ?? '',
            isp: data['isp'] ?? 'Tor Network',
          );
        }
      }
    } catch (_) {}
  }

  void _startStatusPolling() {
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      if (_status != VpnStatus.connected) return;
      try {
        final res = await http
            .get(Uri.parse('$_backendUrl/api/status'))
            .timeout(const Duration(seconds: 5));
        final body = jsonDecode(res.body);
        final data = body['data'];
        if (data != null) {
          _bytesIn = data['bytes_in'] ?? _bytesIn;
          _bytesOut = data['bytes_out'] ?? _bytesOut;
          if (data['tor_ip'] != null && data['tor_ip'] != _vpnIp.ip) {
            await _fetchVpnIp();
          }
        }
        notifyListeners();
      } catch (_) {}
    });
  }

  Future<bool> checkBackend() async {
    try {
      final res = await http
          .get(Uri.parse('$_backendUrl/health'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }
}
