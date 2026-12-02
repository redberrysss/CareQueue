import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDIvOR5e168qG7YJBs6oKY2DShtOr7c06s',
  authDomain: 'khairul-portfolio-apps.firebaseapp.com',
  projectId: 'khairul-portfolio-apps',
  storageBucket: 'khairul-portfolio-apps.firebasestorage.app',
  messagingSenderId: '1051465148349',
  appId: '1:1051465148349:web:9b3c39dd3b78b59a5014d4',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const CareQueueApp());
}

class CareQueueApp extends StatelessWidget {
  const CareQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareQueue',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xff1d6fb8),
        scaffoldBackgroundColor: const Color(0xfff3f7fb),
      ),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const QueueBoard(), const CheckInPage()];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Baris gilir',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'Daftar masuk',
          ),
        ],
      ),
    );
  }
}

class QueueBoard extends StatelessWidget {
  const QueueBoard({super.key});

  Future<void> callNext(BuildContext context, String id) async {
    await FirebaseFirestore.instance
        .collection('care_patients')
        .doc(id)
        .update({'status': 'called', 'calledAt': FieldValue.serverTimestamp()});
  }

  Future<void> complete(BuildContext context, String id) async {
    await FirebaseFirestore.instance
        .collection('care_patients')
        .doc(id)
        .update({'status': 'done', 'doneAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('care_patients')
          .where('status', whereIn: ['waiting', 'called'])
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final waiting = docs.where((d) => d.data()['status'] == 'waiting').toList();
        final called = docs.where((d) => d.data()['status'] == 'called').toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('d MMMM · HH:mm').format(DateTime.now()),
                        style: const TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Baris gilir klinik',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Muat semula',
                  onPressed: () {},
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Menunggu',
                    value: '${waiting.length}',
                    color: Colors.orange,
                    icon: Icons.hourglass_empty,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Sedang dipanggil',
                    value: '${called.length}',
                    color: Colors.green,
                    icon: Icons.campaign_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (called.isNotEmpty) ...[
              const Text(
                'Sedang dipanggil',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...called.map((d) {
                final data = d.data();
                return Card(
                  color: Colors.green.shade50,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      child: Text('${data['ticket']}'),
                    ),
                    title: Text(
                      data['name'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(data['reason'] ?? ''),
                    trailing: FilledButton(
                      onPressed: () => complete(context, d.id),
                      child: const Text('Selesai'),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 16),
            const Text(
              'Menunggu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (waiting.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Tiada pesakit menunggu.')),
              ),
            ...waiting.map((d) {
              final data = d.data();
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${data['ticket']}')),
                  title: Text(data['name'] ?? ''),
                  subtitle: Text(
                    '${data['reason'] ?? ''} · didaftarkan ${_time(data['createdAt'])}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () => callNext(context, d.id),
                    child: const Text('Panggil'),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  String _time(dynamic ts) {
    if (ts is Timestamp) {
      return DateFormat('HH:mm').format(ts.toDate());
    }
    return '—';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            Text(label, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class CheckInPage extends StatefulWidget {
  const CheckInPage({super.key});

  @override
  State<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends State<CheckInPage> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final reason = TextEditingController();
  bool saving = false;

  Future<void> submit() async {
    if (name.text.trim().isEmpty || reason.text.trim().isEmpty) return;
    setState(() => saving = true);
    final col = FirebaseFirestore.instance.collection('care_patients');
    final counter = await col.count().get();
    final ticket = (counter.count ?? 0) + 1;
    await col.add({
      'name': name.text.trim(),
      'phone': phone.text.trim(),
      'reason': reason.text.trim(),
      'ticket': ticket,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    setState(() {
      saving = false;
      name.clear();
      phone.clear();
      reason.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Nombor giliran $ticket didaftarkan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Daftar masuk',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Isi maklumat pesakit. Nombor giliran dijana secara automatik.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: name,
          decoration: const InputDecoration(
            labelText: 'Nama pesakit',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'No. telefon',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: reason,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Sebab lawatan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: saving ? null : submit,
          icon: saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.confirmation_number_outlined),
          label: const Text('Ambil nombor giliran'),
        ),
        const SizedBox(height: 28),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Nota demo',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Data disimpan dalam Firestore dan dikongsi secara langsung '
                  'antara tab pesakit dan kaunter. Sila guna data sintetik.',
                  style: TextStyle(color: Colors.black54, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
