import 'package:flutter/material.dart';

import '../api_service.dart';
import 'topics_page.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getCourses();
      if (!mounted) return;
      setState(() => _courses = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([Map<String, dynamic>? course]) async {
    final changed = await Navigator.push<bool>(context,
      MaterialPageRoute(builder: (_) => CourseFormPage(course: course)));
    if (changed == true) _load();
  }

  Future<void> _delete(Map<String, dynamic> course) async {
    final agree = await showDialog<bool>(context: context, builder: (ctx) =>
      AlertDialog(
        title: const Text('Dersi sil'),
        content: Text('${course['name']} silinsin mi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (agree != true) return;
    try {
      await ApiService.deleteCourse(course['id'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ders silindi.')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Derslerim')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        label: const Text('Ders Ekle'),
        icon: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
                  FilledButton(onPressed: _load, child: const Text('Tekrar dene')),
                ]))
              : _courses.isEmpty
                  ? const Center(child: Text('Henüz ders eklenmemiş. + ile ekle.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
                        itemCount: _courses.length,
                        itemBuilder: (_, index) {
                          final course = _courses[index];
                          return Card(child: ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: Text(course['name']?.toString() ?? ''),
                            subtitle: Text(course['description']?.toString() ?? ''),
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => TopicsPage(
                                  courseId: course['id'] as int,
                                  courseName: course['name']?.toString() ?? '',
                                ))),
                            trailing: PopupMenuButton<String>(
                              onSelected: (choice) {
                                if (choice == 'edit') _openForm(course);
                                if (choice == 'delete') _delete(course);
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

class CourseFormPage extends StatefulWidget {
  final Map<String, dynamic>? course;
  const CourseFormPage({super.key, this.course});

  @override
  State<CourseFormPage> createState() => _CourseFormPageState();
}

class _CourseFormPageState extends State<CourseFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.course?['name']?.toString());
    _description = TextEditingController(text: widget.course?['description']?.toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.course == null) {
        await ApiService.createCourse(_name.text.trim(), _description.text.trim());
      } else {
        await ApiService.updateCourse(widget.course!['id'] as int,
            _name.text.trim(), _description.text.trim(),
            categoryId: widget.course!['categoryId'] as int?);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.course == null ? 'Ders Ekle' : 'Ders Düzenle')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 150,
              decoration: const InputDecoration(labelText: 'Ders adı'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ders adı boş olamaz.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Açıklama (isteğe bağlı)'),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Kaydediliyor...' : 'Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
