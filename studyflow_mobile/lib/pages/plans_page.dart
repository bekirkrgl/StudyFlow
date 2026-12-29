import '../study_rules.dart';
import 'package:flutter/material.dart';

import '../api_service.dart';

class PlansPage extends StatefulWidget {
  const PlansPage({super.key});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  List<Map<String, dynamic>> _plans = [];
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
      final data = await ApiService.getPlans();
      if (mounted) setState(() => _plans = data);
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final changed = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => PlanFormPage(plan: item)));
    if (changed == true) _load();
  }

  Future<void> _delete(Map<String, dynamic> plan) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
        AlertDialog(title: const Text('Planı sil'),
            content: Text('${plan['title']} silinsin mi?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Vazgeç')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Sil')),
            ]));
    if (ok != true) return;
    try {
      await ApiService.deletePlan(plan['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  DateTime _anchor = DateTime.now();
  PlanRange _range = PlanRange.all;

  Future<void> _chooseDay() async {
    final day = await showDatePicker(context: context,
        initialDate: _anchor, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (day == null || !mounted) return;
    setState(() {
      _anchor = day;
      if (_range == PlanRange.all) _range = PlanRange.day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _plans.where((row) => matchesPlan(
        row['plannedDate'].toString(), _anchor, _range)).toList();
    final monday = calendarDay(_anchor).subtract(Duration(days: _anchor.weekday - 1));
    String label(DateTime d) => '${d.day}.${d.month}.${d.year}';
    return Scaffold(
      appBar: AppBar(title: const Text('Çalışma Planım')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(), icon: const Icon(Icons.add),
        label: const Text('Plan Ekle'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(spacing: 6, children: [
            for (final entry in const {
              PlanRange.all: 'Tümü', PlanRange.day: 'Gün', PlanRange.week: 'Hafta'
            }.entries)
              ChoiceChip(label: Text(entry.value), selected: _range == entry.key,
                  onSelected: (_) => setState(() => _range = entry.key)),
          ]),
        ),
        TextButton.icon(onPressed: _chooseDay, icon: const Icon(Icons.event),
          label: Text(_range == PlanRange.week
              ? '${label(monday)} – ${label(monday.add(const Duration(days: 6)))}'
              : 'Tarih seç · ${label(_anchor)}')),
        Expanded(child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                  children: [
                    if (visible.isEmpty)
                      const Center(child: Text('Bu görünümde plan yok.')),
                    for (final item in visible)
                      Card(child: ListTile(
                        title: Text(item['title'].toString()),
                        subtitle: Text("${item['plannedDate']}  "
                            "${item['startTime']} – ${item['endTime']}"),
                        onTap: () => _edit(item),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _edit(item);
                            if (v == 'delete') _delete(item);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                            PopupMenuItem(value: 'delete', child: Text('Sil')),
                          ],
                        ),
                      )),
                  ],
                ),
              )),
      ]),
    );
  }
}

class PlanFormPage extends StatefulWidget {
  final Map<String, dynamic>? plan;
  const PlanFormPage({super.key, this.plan});

  @override
  State<PlanFormPage> createState() => _PlanFormPageState();
}

class _PlanFormPageState extends State<PlanFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  int _courseId = 0;
  bool _saving = false;
  List<Map<String, dynamic>> _courses = [];

  static DateTime _parseDate(dynamic value) =>
      DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();

  static TimeOfDay _parseTime(dynamic value, TimeOfDay fallback) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value?.toString() ?? '');
    if (match == null) return fallback;
    return TimeOfDay(hour: int.parse(match.group(1)!),
        minute: int.parse(match.group(2)!));
  }

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.plan?['title']?.toString());
    _description = TextEditingController(text: widget.plan?['description']?.toString());
    _date = _parseDate(widget.plan?['plannedDate']);
    _start = _parseTime(widget.plan?['startTime'], const TimeOfDay(hour: 14, minute: 0));
    _end = _parseTime(widget.plan?['endTime'], const TimeOfDay(hour: 15, minute: 0));
    _courseId = widget.plan?['courseId'] as int? ?? 0;
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await ApiService.getCourses();
      if (mounted) setState(() => _courses = courses);
    } catch (_) {}
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _dateJson(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static String _timeJson(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}:00';
  static int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context, initialDate: _date,
      firstDate: DateTime(2020), lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final selected = await showTimePicker(context: context,
        initialTime: isStart ? _start : _end);
    if (selected != null) {
      setState(() { if (isStart) { _start = selected; } else { _end = selected; } });
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_minutes(_end) <= _minutes(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bitiş saati başlangıçtan sonra olmalı.'),
      ));
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.savePlan({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'courseId': _courseId == 0 ? null : _courseId,
        'plannedDate': _dateJson(_date),
        'startTime': _timeJson(_start),
        'endTime': _timeJson(_end),
      }, id: widget.plan?['id'] as int?);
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
      appBar: AppBar(title: Text(widget.plan == null ? 'Plan Ekle' : 'Plan Düzenle')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(18), children: [
          TextFormField(
            controller: _title,
            maxLength: 150,
            decoration: const InputDecoration(labelText: 'Çalışma başlığı'),
            validator: (v) => v == null || v.trim().isEmpty ? 'Başlık gerekli.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            maxLength: 500,
            decoration: const InputDecoration(labelText: 'Açıklama'),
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
                child: Text(c['name'].toString()),
              )),
            ],
            onChanged: (v) => setState(() => _courseId = v ?? 0),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text('Tarih: ${_date.day}.${_date.month}.${_date.year}')),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => _pickTime(true),
                child: Text('Başlangıç: ${_start.format(context)}'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: () => _pickTime(false),
                child: Text('Bitiş: ${_end.format(context)}'))),
          ]),
          const SizedBox(height: 20),
          FilledButton(onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Kaydediliyor...' : 'Kaydet')),
        ]),
      ),
    );
  }
}
