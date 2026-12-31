import 'package:flutter/material.dart';

void main() => runApp(const AllianceGuardianApp());

const navy = Color(0xFF002C51);
const mint = Color(0xFF9CE7B0);
const slate = Color(0xFF678198);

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
        scaffoldBackgroundColor: const Color(0xFFF5F8FA),
        fontFamily: 'Roboto',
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
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.shield_moon_rounded, size: 64, color: navy),
                  const SizedBox(height: 16),
                  const Text('Alliance Guardian',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: navy)),
                  const SizedBox(height: 8),
                  const Text('مرافقة المعتمرين دون إنترنت',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, color: slate)),
                  const SizedBox(height: 32),
                  RoleCard(
                    icon: Icons.person_pin_circle_outlined,
                    title: 'أنا معتمر',
                    subtitle: 'الانضمام إلى مجموعة المرشد',
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PilgrimScreen())),
                  ),
                  const SizedBox(height: 14),
                  RoleCard(
                    icon: Icons.support_agent_rounded,
                    title: 'أنا مرشد',
                    subtitle: 'إنشاء مجموعة ومتابعة حالة الاتصال',
                    onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const GuideScreen())),
                  ),
                  const SizedBox(height: 22),
                  const PrototypeNotice(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoleCard extends StatelessWidget {
  const RoleCard({super.key, required this.icon, required this.title,
    required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFDAE4EA))),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          CircleAvatar(radius: 27, backgroundColor: const Color(0xFFDAF6E1),
            child: Icon(icon, color: navy, size: 29)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 14, color: slate)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: slate),
        ]),
      ),
    ),
  );
}

class PilgrimScreen extends StatefulWidget {
  const PilgrimScreen({super.key});
  @override
  State<PilgrimScreen> createState() => _PilgrimScreenState();
}

class _PilgrimScreenState extends State<PilgrimScreen> {
  final code = TextEditingController();
  @override
  void dispose() { code.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('وضع المعتمر')),
    body: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.bluetooth_searching_rounded, size: 58, color: navy),
        const SizedBox(height: 16),
        const Text('الانضمام إلى مجموعة المرشد', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 10),
        const Text('أدخل رمز المجموعة الذي يعرضه المرشد، ثم أكّد طلب الاقتران على الهاتفين.',
          textAlign: TextAlign.center, style: TextStyle(color: slate, height: 1.5)),
        const SizedBox(height: 28),
        TextField(controller: code, textCapitalization: TextCapitalization.characters,
          textAlign: TextAlign.center, maxLength: 6,
          decoration: const InputDecoration(labelText: 'رمز المجموعة',
            hintText: 'مثال: A7K2Q9', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: null,
          icon: const Icon(Icons.bluetooth), label: const Text('بدء الاقتران بالبلوتوث')),
        const SizedBox(height: 10),
        const Text('زر الاقتران سيتفعّل بعد دمج واختبار BLE الحقيقي.',
          textAlign: TextAlign.center, style: TextStyle(color: slate, fontSize: 12)),
        const Spacer(),
        const PrototypeNotice(),
      ]),
    ),
  );
}

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('وضع المرشد')),
    body: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.groups_2_outlined, size: 58, color: navy),
        const SizedBox(height: 16),
        const Text('إنشاء مجموعة العمرة', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 10),
        const Text('ينشئ المرشد جلسة محلية مؤقتة، ويشارك رمزها مع المعتمرين لإتمام الاقتران المباشر.',
          textAlign: TextAlign.center, style: TextStyle(color: slate, height: 1.5)),
        const SizedBox(height: 28),
        const ListTile(leading: Icon(Icons.radar, color: navy),
          title: Text('نطاق التنبيه المستهدف'), subtitle: Text('حوالي 30 متراً — تقديري')),
        const ListTile(leading: Icon(Icons.wifi_off, color: navy),
          title: Text('الاتصال'), subtitle: Text('Bluetooth Low Energy دون إنترنت')),
        const Spacer(),
        FilledButton.icon(onPressed: null,
          icon: const Icon(Icons.add_link), label: const Text('إنشاء مجموعة وبدء البلوتوث')),
        const SizedBox(height: 10),
        const Text('سيُفعّل إنشاء المجموعة بعد دمج طبقة BLE واختبارها على أجهزة فعلية.',
          textAlign: TextAlign.center, style: TextStyle(color: slate, fontSize: 12)),
        const SizedBox(height: 16),
        const PrototypeNotice(),
      ]),
    ),
  );
}

class PrototypeNotice extends StatelessWidget {
  const PrototypeNotice({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: const Color(0xFFFFF5DF),
      borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFEBD8A9))),
    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.info_outline, color: Color(0xFF8A641B)),
      SizedBox(width: 9),
      Expanded(child: Text('نسخة واجهة تجريبية: لا يوجد اتصال بلوتوث فعلي أو تنبيهات ابتعاد في هذه المرحلة.',
        style: TextStyle(color: Color(0xFF73551A), height: 1.4, fontSize: 13))),
    ]),
  );
}
