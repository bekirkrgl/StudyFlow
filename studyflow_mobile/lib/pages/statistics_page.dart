import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api_service.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  Map<String, dynamic>? _stats;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final value = await ApiService.getStatistics();
      if (mounted) setState(() => _stats = value);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistikler')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!),
                  FilledButton(onPressed: _load, child: const Text('Yeniden dene')),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(18), children: [
                    _statCard('Toplam çalışma (dk)', _stats!['totalMinutes'].toString(),
                        Icons.timer),
                    _statCard('Son 7 gün (dk)', _stats!['last7DaysMinutes'].toString(),
                        Icons.date_range),
                    _statCard('Oturum sayısı', _stats!['sessionCount'].toString(),
                        Icons.history),
                    _statCard('Tamamlanan görev',
                        '${_stats!['completedTasks']} / ${_stats!['taskCount']}',
                        Icons.task_alt),
                    const SizedBox(height: 16),
                    const Text('Son 7 Günün Çalışma Süresi',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    ..._dailyRows(),
                    const SizedBox(height: 50),
                  ]),
                ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) =>
      Card(child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(value, style: const TextStyle(
            fontSize: 18, fontWeight: FontWeight.bold)),
      ));

  List<Widget> _dailyRows() {
    final items = ApiService.asItems(_stats!['dailyMinutes']);
    var maxValue = 1.0;
    for (final item in items) {
      maxValue = math.max(maxValue, (item['minutes'] as num).toDouble());
    }
    return items.map((item) {
      final minutes = (item['minutes'] as num).toDouble();
      return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child:
        Row(children: [
          SizedBox(width: 90, child: Text(item['date'].toString().substring(5))),
          Expanded(child: LinearProgressIndicator(
              value: (minutes / maxValue).clamp(0.0, 1.0).toDouble(), minHeight: 12)),
          const SizedBox(width: 10),
          SizedBox(width: 54, child: Text('${minutes.toStringAsFixed(1)} dk')),
        ]),
      );
    }).toList();
  }
}
