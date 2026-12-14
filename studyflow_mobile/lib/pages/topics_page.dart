import 'package:flutter/material.dart';

import '../api_service.dart';

class TopicsPage extends StatefulWidget {
  final int courseId;
  final String courseName;
  const TopicsPage({super.key, required this.courseId, required this.courseName});

  @override
  State<TopicsPage> createState() => _TopicsPageState();
}

class _TopicsPageState extends State<TopicsPage> {
  List<Map<String, dynamic>> _topics = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getTopics(widget.courseId);
      if (mounted) setState(() => _topics = data);
    } catch (e) {
      if (mounted) _notify(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notify(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _edit([Map<String, dynamic>? topic]) async {
    final controller = TextEditingController(text: topic?['title']?.toString());
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(topic == null ? 'Konu Ekle' : 'Konu Düzenle'),
        content: Form(key: formKey, child: TextFormField(
          controller: controller,
          autofocus: true,
          maxLength: 150,
          decoration: const InputDecoration(labelText: 'Konu adı'),
          validator: (v) => v == null || v.trim().isEmpty
              ? 'Konu adı gerekli.' : null,
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, controller.text.trim());
            }
          }, child: const Text('Kaydet')),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    try {
      await ApiService.saveTopic(widget.courseId, result,
          topic?['isCompleted'] == true, id: topic?['id'] as int?);
      _load();
    } catch (e) {
      if (mounted) _notify(e.toString());
    }
  }

  Future<void> _toggle(Map<String, dynamic> topic, bool done) async {
    try {
      await ApiService.saveTopic(widget.courseId,
          topic['title'].toString(), done, id: topic['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e.toString());
    }
  }

  Future<void> _delete(Map<String, dynamic> topic) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      AlertDialog(
        title: const Text('Konuyu sil'),
        content: Text('${topic['title']} silinsin mi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil')),
        ],
      ));
    if (ok != true) return;
    try {
      await ApiService.deleteTopic(widget.courseId, topic['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.courseName} - Konular')),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(), icon: const Icon(Icons.add),
          label: const Text('Konu Ekle')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _topics.isEmpty
              ? const Center(child: Text('Henüz konu yok. + ile ekle.'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: _topics.length,
                  itemBuilder: (_, i) {
                    final topic = _topics[i];
                    return Card(child: ListTile(
                      leading: Checkbox(
                        value: topic['isCompleted'] == true,
                        onChanged: (v) => _toggle(topic, v ?? false),
                      ),
                      title: Text(topic['title']?.toString() ?? ''),
                      subtitle: Text(topic['isCompleted'] == true
                          ? 'Tamamlandı' : 'Devam ediyor'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _edit(topic);
                          if (v == 'delete') _delete(topic);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                          PopupMenuItem(value: 'delete', child: Text('Sil')),
                        ],
                      ),
                    ));
                  }),
    );
  }
}
