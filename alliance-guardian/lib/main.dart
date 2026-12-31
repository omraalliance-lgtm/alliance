// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'services/guardian_ble_service.dart';
import 'services/guardian_crypto.dart';
import 'services/guardian_proximity_monitor.dart';

void main() => runApp(const AllianceGuardianApp());
const navy = Color(0xFF002C51);
const slate = Color(0xFF678198);

class AllianceGuardianApp extends StatelessWidget {
  const AllianceGuardianApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Alliance Guardian',
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: navy),
      scaffoldBackgroundColor: const Color(0xFFF5F8FA), fontFamily: 'Roboto'),
    home: const RoleScreen(),
  );
}

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(padding: const EdgeInsets.all(24), child: Column(
        mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.shield_moon_rounded, size: 64, color: navy),
          const SizedBox(height: 16),
          const Text('Alliance Guardian', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 8),
          const Text('مرافقة المعتمرين دون إنترنت', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: slate)),
          const SizedBox(height: 32),
          RoleCard(icon: Icons.person_pin_circle_outlined, title: 'أنا معتمر',
            subtitle: 'البحث عن جهاز المرشد عبر البلوتوث',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PilgrimScreen()))),
          const SizedBox(height: 14),
          RoleCard(icon: Icons.support_agent_rounded, title: 'أنا مرشد',
            subtitle: 'إظهار خدمة Alliance Guardian للأجهزة القريبة',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GuideScreen()))),
          const SizedBox(height: 22),
          const PrototypeNotice(),
        ],
      )),
    ))),
  );
}

class RoleCard extends StatelessWidget {
  const RoleCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon; final String title; final String subtitle; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0, color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFDAE4EA))),
    child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
        CircleAvatar(radius: 27, backgroundColor: const Color(0xFFDAF6E1),
          child: Icon(icon, color: navy, size: 29)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 4), Text(subtitle, style: const TextStyle(fontSize: 14, color: slate)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: slate),
      ]))),
  );
}


class PairingQrScannerScreen extends StatefulWidget {
  const PairingQrScannerScreen({super.key});

  @override
  State<PairingQrScannerScreen> createState() => _PairingQrScannerScreenState();
}

class _PairingQrScannerScreenState extends State<PairingQrScannerScreen> {
  bool _handled = false;

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      try {
        // Validate the secret before returning it to the Pilgrim screen.
        GuardianCryptoSession.fromPairingBundle(value);
        _handled = true;
        Navigator.of(context).pop(value);
        return;
      } on FormatException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('رمز QR غير صالح لـ Alliance Guardian.')),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر قراءة رمز الربط. حاول مرة أخرى.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مسح رمز ربط المرشد')),
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          onDetect: _onDetect,
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'وجّه الكاميرا نحو رمز QR الظاهر في هاتف المرشد. لا تشارك الرمز مع أشخاص آخرين.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, height: 1.4),
            ),
          ),
        ),
      ],
    ),
  );
}

class PilgrimScreen extends StatefulWidget {
  const PilgrimScreen({super.key});
  @override
  State<PilgrimScreen> createState() => _PilgrimScreenState();
}
class _PilgrimScreenState extends State<PilgrimScreen> {
  final GuardianBleService _ble = GuardianBleService();
  final TextEditingController _pairingCodeController = TextEditingController();
  StreamSubscription<GuardianBleDevice>? _subscription;
  final List<GuardianBleDevice> _devices = [];
  String _status = 'اضغط على البحث لاكتشاف أجهزة المرشد القريبة.';
  bool _busy = false, _scanning = false, _connected = false;
  Timer? _heartbeatTimer;
  Timer? _proximityTimer;
  Timer? _rssiTimer;
  bool _readingRssi = false;
  bool _sendingHeartbeat = false;
  final GuardianProximityMonitor _proximity = GuardianProximityMonitor();
  bool _proximityAlerted = false;

  @override
  void initState() {
    super.initState();
    _proximityTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_connected) return;
      final state = _proximity.evaluate();
      if (state == GuardianProximityState.separationSuspected && !_proximityAlerted) {
        _proximityAlerted = true;
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
        setState(() => _status = 'تحذير: الإشارة ضعيفة باستمرار، يُحتمل أن المعتمر ابتعد.');
      } else if (state == GuardianProximityState.nearby && _proximityAlerted) {
        _proximityAlerted = false;
        setState(() => _status = 'عادت الإشارة إلى المستوى الجيد.');
      }
    });
    _subscription = _ble.discoveries.listen((device) {
      if (!mounted) return;
      setState(() {
        final i = _devices.indexWhere((item) => item.peripheral == device.peripheral);
        if (i >= 0) { _devices[i] = device; } else { _devices.add(device); }
      });
    });
  }


  Future<void> _scanPairingQr() async {
    if (_busy || _connected) return;
    final bundle = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const PairingQrScannerScreen()),
    );
    if (!mounted || bundle == null) return;
    try {
      GuardianCryptoSession.fromPairingBundle(bundle);
      setState(() {
        _pairingCodeController.text = bundle;
        _status = 'تم قبول رمز الربط من QR. ابحث الآن عن جهاز المرشد بالبلوتوث.';
      });
    } catch (_) {
      setState(() => _status = 'رمز الربط غير صالح. اطلب من المرشد إنشاء رمز جديد.');
    }
  }

  Future<void> _connect(GuardianBleDevice device) async {
    if (_busy || _connected) return;
    setState(() => _busy = true);
    try {
      _ble.configureSession(_pairingCodeController.text);
      await _ble.connectToGuide(device.peripheral);
      if (!mounted) return;
      setState(() {
        _connected = true;
        _proximity.reset();
        _proximityAlerted = false;
        _status = 'تم الاتصال بالمرشد. نرسل إشارة متابعة كل ثانيتين.';
      });
      unawaited(_sampleConnectedRssi());
      _rssiTimer = Timer.periodic(const Duration(seconds: 2), (_) => _sampleConnectedRssi());
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
        // Do not overlap GATT writes: ordered sequence numbers must arrive in order.
        if (_sendingHeartbeat || !_connected) return;
        _sendingHeartbeat = true;
        try {
          await _ble.sendHeartbeat();
        } catch (error) {
          _heartbeatTimer?.cancel();
          _rssiTimer?.cancel();
          if (mounted) {
            setState(() {
              _connected = false;
              _proximity.reset();
              _proximityAlerted = true;
              _status = 'انقطع الاتصال بالمرشد: $error';
            });
            SystemSound.play(SystemSoundType.alert);
            HapticFeedback.heavyImpact();
          }
          unawaited(_ble.disconnectGuide());
        } finally {
          _sendingHeartbeat = false;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'تعذر الاتصال: $error');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _sampleConnectedRssi() async {
    if (!_connected || _readingRssi) return;
    _readingRssi = true;
    try {
      final rssi = await _ble.readConnectedRssi();
      if (!mounted || !_connected) return;
      setState(() => _proximity.addSample(rssi));
    } catch (_) {
      // A transient RSSI read failure is not proof of separation. The heartbeat
      // watchdog and connection state remain the authoritative link checks.
    } finally {
      _readingRssi = false;
    }
  }

  Future<void> _toggleScan() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_scanning) {
        await _ble.stopScanning();
        if (mounted) setState(() { _scanning = false; _status = 'توقف البحث.'; });
      } else {
        final allowed = await _ble.requestPermissions();
        if (!allowed) throw StateError('لم يتم منح صلاحية البلوتوث.');
        await _ble.startScanning();
        if (mounted) setState(() { _scanning = true; _devices.clear(); _proximity.reset(); _proximityAlerted = false; _status = 'البحث جارٍ عن أجهزة Alliance Guardian...'; });
      }
    } catch (error) {
      if (mounted) setState(() => _status = 'تعذر تشغيل البلوتوث: $error');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  void dispose() { _pairingCodeController.dispose(); _proximityTimer?.cancel(); _rssiTimer?.cancel(); _heartbeatTimer?.cancel(); _subscription?.cancel(); unawaited(_ble.dispose()); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('وضع المعتمر')),
    body: Padding(padding: const EdgeInsets.all(22), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.bluetooth_searching_rounded, size: 58, color: navy),
        const SizedBox(height: 16),
        const Text('البحث عن المرشد', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 10),
        Text(_status, textAlign: TextAlign.center, style: const TextStyle(color: slate, height: 1.5)),
        const SizedBox(height: 8),
        Text('حالة الإشارة: ${_proximity.state == GuardianProximityState.nearby ? 'جيدة' : _proximity.state == GuardianProximityState.weakSignal ? 'ضعيفة' : 'اشتباه ابتعاد'}  •  RSSI: ${_proximity.filteredRssi?.toString() ?? '--'} dBm',
          textAlign: TextAlign.center, style: const TextStyle(color: navy, fontWeight: FontWeight.w600)),
        const SizedBox(height: 18),
        TextField(
          controller: _pairingCodeController,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(
            labelText: 'رمز الربط من هاتف المرشد',
            hintText: 'ألصق الرمز الطويل هنا',
            prefixIcon: Icon(Icons.key_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: (_busy || _connected) ? null : _scanPairingQr,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('مسح رمز QR من هاتف المرشد'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: (_busy || _connected) ? null : _toggleScan,
          icon: Icon(_scanning ? Icons.stop_circle_outlined : Icons.bluetooth_searching),
          label: Text(_scanning ? 'إيقاف البحث' : 'ابدأ البحث بالبلوتوث')),
        const SizedBox(height: 16),
        const Text('الأجهزة المكتشفة', style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 8),
        Expanded(child: _devices.isEmpty
          ? const Center(child: Text('لم يتم اكتشاف أجهزة بعد.', style: TextStyle(color: slate)))
          : ListView.builder(itemCount: _devices.length, itemBuilder: (context, i) => Card(
              child: ListTile(leading: const Icon(Icons.bluetooth, color: navy),
                title: Text('جهاز Alliance Guardian ${i + 1}'),
                subtitle: Text('قوة الإشارة: ${_devices[i].rssi} dBm — ليست مسافة بالمتر'),
                trailing: TextButton(onPressed: (_busy || _connected) ? null : () => _connect(_devices[i]),
                  child: const Text('اتصل')))))),
        const PrototypeNotice(),
      ],
    )),
  );
}

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});
  @override
  State<GuideScreen> createState() => _GuideScreenState();
}
class _GuideScreenState extends State<GuideScreen> {
  final GuardianBleService _ble = GuardianBleService();
  String _status = 'لم يبدأ الإعلان عبر البلوتوث.';
  bool _busy = false, _advertising = false;
  StreamSubscription<DateTime>? _heartbeatSubscription;
  Timer? _watchdogTimer;
  bool _heartbeatSeen = false, _separationSuspected = false;
  String _pairingBundle = '';

  @override
  void initState() {
    super.initState();
    _heartbeatSubscription = _ble.heartbeats.listen((time) {
      if (!mounted) return;
      setState(() { _heartbeatSeen = true; _separationSuspected = false; _status = 'وصلت إشارة متابعة من المعتمر: ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'; });
    });
    _watchdogTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final last = _ble.lastHeartbeat;
      if (!mounted || last == null) return;
      final lost = DateTime.now().difference(last) > const Duration(seconds: 10);
      if (lost != _separationSuspected) {
        setState(() {
          _separationSuspected = lost;
          _status = lost ? 'تنبيه: لم تصل إشارة المتابعة منذ أكثر من 10 ثوانٍ.' : 'الاتصال يستقبل إشارات المتابعة.';
        });
        if (lost) {
          SystemSound.play(SystemSoundType.alert);
          HapticFeedback.heavyImpact();
        }
      }
    });
  }

  Future<void> _toggleAdvertising() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_advertising) {
        await _ble.stopGuideAdvertisement();
        _ble.clearSession();
        if (mounted) setState(() { _advertising = false; _pairingBundle = ''; _status = 'تم إيقاف الإعلان وإنهاء الجلسة.'; });
      } else {
        final allowed = await _ble.requestPermissions();
        if (!allowed) throw StateError('لم يتم منح صلاحية البلوتوث.');
        final bundle = await GuardianCryptoSession.createPairingBundle();
        _ble.configureSession(bundle);
        await _ble.startGuideAdvertisement();
        if (mounted) setState(() { _advertising = true; _pairingBundle = bundle; _status = 'الإعلان يعمل. شارك رمز الربط مع المعتمر المقصود فقط.'; });
      }
    } catch (error) {
      if (mounted) setState(() => _status = 'تعذر تشغيل البلوتوث: $error');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  void dispose() { _watchdogTimer?.cancel(); _heartbeatSubscription?.cancel(); unawaited(_ble.dispose()); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('وضع المرشد')),
    body: Padding(padding: const EdgeInsets.all(22), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.groups_2_outlined, size: 58, color: navy),
        const SizedBox(height: 16),
        const Text('إظهار جهاز المرشد', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 10),
        Text(_status, textAlign: TextAlign.center, style: const TextStyle(color: slate, height: 1.5)),
        const SizedBox(height: 22),
        FilledButton.icon(onPressed: _busy ? null : _toggleAdvertising,
          icon: Icon(_advertising ? Icons.stop_circle_outlined : Icons.bluetooth),
          label: Text(_advertising ? 'إيقاف ظهور الجهاز' : 'بدء الإعلان بالبلوتوث')),
        if (_pairingBundle.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDAE4EA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('رمز الربط السري — شاركه مع المعتمر فقط',
                  style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: QrImageView(
                      data: _pairingBundle,
                      version: QrVersions.auto,
                      size: 220,
                      errorCorrectionLevel: QrErrorCorrectLevel.H,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('امسح الرمز بكاميرا هاتف المعتمر',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: slate)),
                const SizedBox(height: 8),
                SelectableText(_pairingBundle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, letterSpacing: 1.0, color: navy)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Clipboard.setData(ClipboardData(text: _pairingBundle)),
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('نسخ رمز الربط'),
                ),
                const Text('الرمز مفتاح عشوائي 256 بت. لا ترسله في مجموعة عامة.',
                  style: TextStyle(fontSize: 12, color: slate)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const ListTile(leading: Icon(Icons.wifi_off, color: navy), title: Text('لا يحتاج إلى الإنترنت'),
          subtitle: Text('يتم الإعلان محلياً عبر Bluetooth Low Energy.')),
        ListTile(leading: Icon(_separationSuspected ? Icons.warning_amber_rounded : Icons.monitor_heart_outlined,
          color: _separationSuspected ? Colors.deepOrange : navy),
          title: Text(_separationSuspected ? 'إشارة المتابعة مفقودة' : (_heartbeatSeen ? 'إشارة المتابعة تعمل' : 'بانتظار أول إشارة')),
          subtitle: const Text('يُشتبه بفقد الاتصال بعد 10 ثوانٍ دون رسالة.')),
        const ListTile(leading: Icon(Icons.radar, color: navy), title: Text('نطاق التنبيه المستهدف'),
          subtitle: Text('حوالي 30 متراً — تقديري وغير مضمون')),
        const Spacer(), const PrototypeNotice(),
      ],
    )),
  );
}

class PrototypeNotice extends StatelessWidget {
  const PrototypeNotice({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFFFFF5DF), borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFEBD8A9))),
    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline, color: Color(0xFF8A641B)), const SizedBox(width: 9),
      Expanded(child: Text('تُشفّر نبضات المتابعة الآن بـ AES-256-GCM وتُرفض الرسائل المعدّلة أو المعادة. هذا نموذج اختبار؛ الربط عبر QR متاح الآن في الواجهة، لكن التنبيهات الخلفية لم تُعتمد بعد. لا تعتمد عليه وحده للحماية.',
        style: TextStyle(color: Color(0xFF73551A), height: 1.4, fontSize: 13))),
    ]),
  );
}
