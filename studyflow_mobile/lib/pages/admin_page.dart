import 'package:flutter/material.dart';

import '../api_service.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (AppSession.role != 'Admin') {
      return const Scaffold(body: Center(
        child: Text('Bu sayfaya erişim yetkiniz yok.'),
      ));
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yönetim Paneli'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.people), text: 'Kullanıcılar'),
            Tab(icon: Icon(Icons.category), text: 'Kategoriler'),
          ]),
        ),
        body: const TabBarView(children: [
          _UsersTab(),
          _CategoriesTab(),
        ]),
      ),
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab();
  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];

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
      final list = await ApiService.getAdminUsers();
      if (mounted) setState(() => _users = list);
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeRole(Map<String, dynamic> user) async {
    String role = user['role']?.toString() ?? 'Student';
    final chosen = await showDialog<String>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx, updateDialog) => AlertDialog(
        title: Text('Rol düzenle: ${user['fullName']}'),
        content: DropdownButtonFormField<String>(
          initialValue: role,
          decoration: const InputDecoration(labelText: 'Rol'),
          items: const [
            DropdownMenuItem(value: 'Student', child: Text('Student')),
            DropdownMenuItem(value: 'Admin', child: Text('Admin')),
          ],
          onChanged: (v) => updateDialog(() => role = v ?? 'Student'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, role),
              child: const Text('Kaydet')),
        ],
      )));
    if (chosen == null || chosen == user['role']) return;
    try {
      await ApiService.setUserRole(user['id'] as int, chosen);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _users.length,
        itemBuilder: (_, i) {
          final u = _users[i];
          return Card(child: ListTile(
            title: Text(u['fullName']?.toString() ?? ''),
            subtitle: Text('${u['email']}\nRol: ${u['role']}'),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: 'Rolü değiştir',
              icon: const Icon(Icons.edit),
              onPressed: () => _changeRole(u),
            ),
          ));
        },
      ),
    );
  }
}

class _CategoriesTab extends StatefulWidget {
  const _CategoriesTab();
  @override
  State<_CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<_CategoriesTab> {
  bool _loading = true;
  List<Map<String, dynamic>> _categories = [];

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
      final list = await ApiService.getCategories();
      if (mounted) setState(() => _categories = list);
    } catch (e) {
      if (mounted) _notify(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final name = TextEditingController(text: item?['name']?.toString());
    final desc = TextEditingController(text: item?['description']?.toString());
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item == null ? 'Kategori Ekle' : 'Kategori Düzenle'),
        content: Form(key: form, child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: name, maxLength: 100,
              decoration: const InputDecoration(labelText: 'Kategori adı'),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Kategori adı gerekli.' : null,
            ),
            TextFormField(
              controller: desc, maxLength: 500,
              decoration: const InputDecoration(labelText: 'Açıklama'),
            ),
          ],
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç')),
          FilledButton(onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(ctx, {
                'name': name.text.trim(),
                'description': desc.text.trim(),
              });
            }
          }, child: const Text('Kaydet')),
        ],
      ),
    );
    name.dispose();
    desc.dispose();
    if (result == null) return;
    try {
      await ApiService.saveCategory(result['name']!, result['description']!,
          id: item?['id'] as int?);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) =>
      AlertDialog(title: const Text('Kategoriyi sil'),
          content: Text('${item['name']} silinsin mi?'), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil')),
      ]));
    if (ok != true) return;
    try {
      await ApiService.deleteCategory(item['id'] as int);
      _load();
    } catch (e) {
      if (mounted) _notify(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.all(10),
        child: Align(alignment: Alignment.centerRight,
          child: FilledButton.icon(
            icon: const Icon(Icons.add), label: const Text('Kategori Ekle'),
            onPressed: () => _edit(),
          ),
        ),
      ),
      Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _categories.length,
                itemBuilder: (_, i) {
                  final item = _categories[i];
                  return Card(child: ListTile(
                    title: Text(item['name']?.toString() ?? ''),
                    subtitle: Text(item['description']?.toString() ?? ''),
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
                  ));
                },
              ),
            )),
    ]);
  }
}
