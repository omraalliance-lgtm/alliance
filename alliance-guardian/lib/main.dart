import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const Color navy = Color(0xFF002C51);
const Color slate = Color(0xFF678198);

void main() => runApp(const AllianceGuardianApp());

class AllianceGuardianApp extends StatelessWidget {
  const AllianceGuardianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Alliance Guardian',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
      ),
      home: const RoleScreen(),
    );
  }
}

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.shield_moon_rounded, size: 66, color: navy),
                  const SizedBox(height: 12),
                  const Text(
                    'Alliance Guardian',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: navy),
                  ),
                  const Text(
                    'مرافقة المعتمرين — Alliance Travel',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: slate),
                  ),
                  const SizedBox(height: 28),
                  _RoleCard(
                    icon: Icons.support_agent,
                    title: 'أنا مرشد',
                    subtitle: 'إدارة المجموعة ومتابعة الأعضاء',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const GuardianHome(role: 'guide')),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    icon: Icons.person_pin_circle_outlined,
                    title: 'أنا معتمر',
                    subtitle: 'مشاركة موقعي وطلب المساعدة',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const GuardianHome(role: 'pilgrim')),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'يحتاج التنبيه المتبادل المباشر إلى الإنترنت. في وضع عدم الاتصال يُحفظ آخر موقع على الهاتف.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: slate, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFCCD6DE)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFDAF6E1),
          child: Icon(icon, color: navy),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 19),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: slate),
        onTap: onTap,
      ),
    );
  }
}

class GuardianHome extends StatefulWidget {
  const GuardianHome({super.key, required this.role});
  final String role;

  @override
  State<GuardianHome> createState() => _GuardianHomeState();
}

class _GuardianHomeState extends State<GuardianHome> {
  Position? _position;
  String _status = 'لم يتم تحديد الموقع بعد';
  String _code = '';
  bool _busy = false;

  bool get _guide => widget.role == 'guide';

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('lastLat');
    final lon = prefs.getDouble('lastLon');
    if (lat != null && lon != null && mounted) {
      setState(() {
        _status = 'آخر موقع محفوظ: ${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';
      });
    }
  }

  Future<bool> _ensureLocationPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) setState(() => _status = 'فعّل GPS من إعدادات الهاتف.');
      return false;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => _status = 'صلاحية الموقع غير متاحة.');
      return false;
    }
    return true;
  }

  Future<void> _locate() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!await _ensureLocationPermission()) return;
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('lastLat', position.latitude);
      await prefs.setDouble('lastLon', position.longitude);
      await prefs.setDouble('lastAccuracy', position.accuracy);
      await prefs.setInt('lastTime', position.timestamp.millisecondsSinceEpoch);
      if (mounted) {
        setState(() {
          _position = position;
          _status = 'تم تسجيل موقعك على هذا الهاتف.';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _status = 'تعذر تحديد الموقع: تحقق من GPS والصلاحيات.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _newCode() {
    final value = DateTime.now().microsecondsSinceEpoch.toRadixString(36).toUpperCase();
    setState(() => _code = 'AT-${value.substring(value.length - 6)}');
  }

  Future<String?> _helpMessage() async {
    Position? position = _position;
    if (position == null) {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('lastLat');
      final lon = prefs.getDouble('lastLon');
      if (lat != null && lon != null) {
        return 'طلب مساعدة من Alliance Guardian. آخر موقع مسجل: https://maps.google.com/?q=$lat,$lon';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حدد موقعك أولاً.')),
        );
      }
      return null;
    }
    return 'طلب مساعدة من Alliance Guardian. موقعي: https://maps.google.com/?q=${position.latitude},${position.longitude}';
  }

  Future<void> _sendSos() async {
    final message = await _helpMessage();
    if (message == null) return;
    final uri = Uri(scheme: 'sms', queryParameters: {'body': message});
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تطبيق الرسائل.')),
      );
    }
  }

  Future<void> _shareLocation() async {
    final message = await _helpMessage();
    if (message == null) return;
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alliance Guardian'), foregroundColor: navy),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    avatar: Icon(_guide ? Icons.support_agent : Icons.person, color: navy),
                    label: Text(_guide ? 'وضع المرشد' : 'وضع المعتمر'),
                  ),
                  Text(
                    _guide ? 'إدارة المجموعة' : 'موقعي وطلب المساعدة',
                    style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy),
                  ),
                  const SizedBox(height: 8),
                  Text(_guide
                      ? 'أنشئ رمز المجموعة وشاركه مع المعتمرين.'
                      : 'سجّل موقعك وشاركه مع المرشد عند الحاجة.'),
                  if (_guide) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _newCode,
                      icon: const Icon(Icons.qr_code),
                      label: const Text('إنشاء رمز المجموعة'),
                    ),
                    if (_code.isNotEmpty)
                      SelectableText(
                        'رمز المجموعة: $_code',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: navy),
                      ),
                  ],
                  const Divider(height: 28),
                  const Text('آخر موقع مسجل', style: TextStyle(color: slate)),
                  Text(
                    _position == null
                        ? 'غير متوفر في هذه الجلسة'
                        : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy),
                  ),
                  if (_position != null)
                    Text('دقة GPS التقريبية: ±${_position!.accuracy.toStringAsFixed(0)} متر'),
                  Text(_status, style: const TextStyle(color: slate)),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : _locate,
                    icon: const Icon(Icons.my_location),
                    label: Text(_busy ? 'جارٍ تحديد الموقع…' : 'تحديد موقعي الآن'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _sendSos,
                    icon: const Icon(Icons.sos),
                    label: const Text('طلب المساعدة برسالة SMS'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _shareLocation,
                    icon: const Icon(Icons.share),
                    label: const Text('مشاركة آخر موقع'),
                  ),
                ],
              ),
            ),
          ),
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'مهم: مسافة 30 متر هي الإعداد المستهدف، وليست قياساً متاحاً في هذه النسخة. لا يمكن مقارنة موقع هاتفين دون قناة اتصال. سيعمل حفظ آخر موقع دون إنترنت بعد منح صلاحية الموقع، أما التنبيه المتبادل والمزامنة فيحتاجان اتصالاً وخادماً.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
