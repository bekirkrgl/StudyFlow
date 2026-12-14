import 'dart:async';

import 'package:flutter/material.dart';

import '../api_service.dart';

class SessionsPage extends StatefulWidget {
  const SessionsPage({super.key});

  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _courses = [];
  DateTime? _startedAt;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  int _courseId = 0;
  bool _saving = false;
  bool _loading = true;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _note.dispose();
    super.dispose();
  }

  void _notify(Object message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message.toString())));

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getSessions();
      final courses = await ApiService.getCourses();
      if (mounted) setState(() { _sessions = data; _courses = courses; });
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _start() {
    _ticker?.cancel();
    setState(() {
      _startedAt = DateTime.now().toUtc();
      _elapsed = Duration.zero;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _startedAt == null) return;
      setState(() => _elapsed = DateTime.now().toUtc().difference(_startedAt!));
    });
  }

  Future<void> _stop() async {
    final start = _startedAt;
    if (start == null) return;
    final end = DateTime.now().toUtc();
    if (end.difference(start).inSeconds < 1) {
      _notify('Kaydetmek için en az bir saniye çalışmalısın.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.createSession(
          start: start, end: end,
          courseId: _courseId == 0 ? null : _courseId,
          notes: _note.text.trim());
      _ticker?.cancel();
      setState(() { _startedAt = null; _elapsed = Duration.zero; });
      _note.clear();
      _notify('Çalışma oturumu kaydedildi.');
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> session) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      AlertDialog(title: const Text('Oturumu sil'),
          content: const Text('Bu çalışma kaydı silinsin mi?'), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil')),
      ]));
    if (ok != true) return;
    try {
      await ApiService.deleteSession(session['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  static String _duration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _sessionDuration(Map<String, dynamic> item) {
    final start = DateTime.tryParse(item['startedAt']?.toString() ?? '');
    final end = DateTime.tryParse(item['endedAt']?.toString() ?? '');
    if (start == null || end == null) return 'Süre bilinmiyor';
    final minutes = end.difference(start).inMinutes;
    return '${minutes < 1 ? 1 : minutes} dk';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Çalışma Oturumlarım')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child:
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_startedAt == null ? 'Yeni çalışma oturumu' : 'Çalışma sürüyor',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Center(child: Text(_duration(_elapsed),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold))),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _courseId == 0 || _courses.any((c) => c['id'] == _courseId)
                  ? _courseId : 0,
              decoration: const InputDecoration(labelText: 'Ders (isteğe bağlı)'),
              items: [
                const DropdownMenuItem(value: 0, child: Text('Ders seçme')),
                ..._courses.map((c) => DropdownMenuItem<int>(
                    value: c['id'] as int, child: Text(c['name'].toString()))),
              ],
              onChanged: _startedAt == null
                  ? (v) => setState(() => _courseId = v ?? 0)
                  : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : (_startedAt == null ? _start : _stop),
              icon: Icon(_startedAt == null ? Icons.play_arrow : Icons.stop),
              label: Text(_startedAt == null ? 'Başlat' : 'Bitir ve Kaydet'),
            ),
            if (_startedAt != null) const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Kaydedilmeden bu ekrandan çıkarsan süre saklanmaz.',
                  style: TextStyle(fontSize: 12)),
            ),
          ]),
        )),
        const SizedBox(height: 18),
        const Text('Geçmiş Oturumlar',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (_loading) const Center(child: CircularProgressIndicator()),
        if (!_loading && _sessions.isEmpty)
          const Padding(padding: EdgeInsets.all(12), child: Text('Henüz kayıt yok.')),
        ..._sessions.map((item) {
          final date = DateTime.tryParse(item['startedAt']?.toString() ?? '')
              ?.toLocal();
          final label = date == null ? 'Tarih bilinmiyor'
              : '${date.day}.${date.month}.${date.year} '
                '${date.hour.toString().padLeft(2, '0')}:'
                '${date.minute.toString().padLeft(2, '0')}';
          return Card(child: ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text(_sessionDuration(item)),
            subtitle: Text('$label\n${item['notes'] ?? ''}'),
            isThreeLine: item['notes']?.toString().isNotEmpty == true,
            trailing: IconButton(onPressed: () => _delete(item),
                icon: const Icon(Icons.delete_outline)),
          ));
        }),
      ]),
    );
  }
}
