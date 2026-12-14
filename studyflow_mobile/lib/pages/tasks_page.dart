import 'package:flutter/material.dart';

import '../api_service.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _notify(Object message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message.toString())));

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getTasks();
      if (mounted) setState(() => _items = data);
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final saved = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => TaskFormPage(task: item)));
    if (saved == true) _load();
  }

  Future<void> _complete(Map<String, dynamic> item, bool done) async {
    try {
      final payload = <String, dynamic>{
        'title': item['title'],
        'description': item['description'],
        'taskType': item['taskType'],
        'dueDate': item['dueDate'],
        'courseId': item['courseId'],
        'isCompleted': done,
      };
      await ApiService.saveTask(payload, id: item['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
        AlertDialog(
          title: const Text('Görevi sil'),
          content: Text('${item['title']} silinsin mi?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Vazgeç')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Sil')),
          ],
        ));
    if (ok != true) return;
    try {
      await ApiService.deleteTask(item['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Görevlerim')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(), icon: const Icon(Icons.add),
        label: const Text('Görev Ekle'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('Henüz görev eklenmemiş.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: _items.length,
                    itemBuilder: (_, index) {
                      final task = _items[index];
                      final kind = task['taskType'] == 'Exam' ? 'Sınav' : 'Ödev';
                      final due = task['dueDate']?.toString().split('T').first;
                      return Card(child: ListTile(
                        leading: Checkbox(
                          value: task['isCompleted'] == true,
                          onChanged: (done) => _complete(task, done ?? false),
                        ),
                        title: Text(task['title']?.toString() ?? ''),
                        subtitle: Text('$kind${due == null ? '' : ' • $due'}'),
                        onTap: () => _edit(task),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _edit(task);
                            if (v == 'delete') _delete(task);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                            PopupMenuItem(value: 'delete', child: Text('Sil')),
                          ],
                        ),
                      ));
                    },
                  ),
                ),
    );
  }
}

class TaskFormPage extends StatefulWidget {
  final Map<String, dynamic>? task;
  const TaskFormPage({super.key, this.task});

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  String _type = 'Homework';
  int _courseId = 0;
  DateTime? _due;
  bool _completed = false;
  bool _saving = false;
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?['title']?.toString());
    _description = TextEditingController(text: widget.task?['description']?.toString());
    _type = widget.task?['taskType']?.toString() ?? 'Homework';
    _courseId = widget.task?['courseId'] as int? ?? 0;
    _completed = widget.task?['isCompleted'] == true;
    if (widget.task?['dueDate'] != null) {
      _due = DateTime.tryParse(widget.task!['dueDate'].toString())?.toLocal();
    }
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final list = await ApiService.getCourses();
      if (mounted) setState(() => _courses = list);
    } catch (_) {
      // Ders seçimi isteğe bağlı; API hatası kaydetmeyi engellemez.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: _due ?? DateTime.now(),
    );
    if (date != null) setState(() => _due = date);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      // Öğlen saati tercih edilerek tarih-zaman dönüşümünde gün kayması önlenir.
      final dueUtc = _due == null ? null :
          DateTime(_due!.year, _due!.month, _due!.day, 12).toUtc().toIso8601String();
      await ApiService.saveTask({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'taskType': _type,
        'courseId': _courseId == 0 ? null : _courseId,
        'dueDate': dueUtc,
        'isCompleted': _completed,
      }, id: widget.task?['id'] as int?);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.task == null ? 'Görev Ekle' : 'Görevi Düzenle')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(18), children: [
          TextFormField(
            controller: _title,
            maxLength: 150,
            decoration: const InputDecoration(labelText: 'Görev başlığı'),
            validator: (v) => v == null || v.trim().isEmpty ? 'Başlık gerekli.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLength: 500,
            minLines: 2, maxLines: 4,
            decoration: const InputDecoration(labelText: 'Açıklama'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Görev türü'),
            items: const [
              DropdownMenuItem(value: 'Homework', child: Text('Ödev')),
              DropdownMenuItem(value: 'Exam', child: Text('Sınav')),
            ],
            onChanged: (v) => setState(() => _type = v ?? 'Homework'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _courseId == 0 || _courses.any((c) => c['id'] == _courseId)
                ? _courseId : 0,
            decoration: const InputDecoration(labelText: 'Ders (isteğe bağlı)'),
            items: [
              const DropdownMenuItem(value: 0, child: Text('Ders seçme')),
              ..._courses.map((c) => DropdownMenuItem<int>(
                  value: c['id'] as int,
                  child: Text(c['name'].toString()))),
            ],
            onChanged: (v) => setState(() => _courseId = v ?? 0),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text(_due == null ? 'Son tarih seç (isteğe bağlı)'
                : '${_due!.day}.${_due!.month}.${_due!.year}'),
          ),
          SwitchListTile(
            value: _completed,
            title: const Text('Tamamlandı'),
            onChanged: (v) => setState(() => _completed = v),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Kaydediliyor...' : 'Kaydet'),
          ),
        ]),
      ),
    );
  }
}
