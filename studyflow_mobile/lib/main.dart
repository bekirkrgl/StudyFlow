import 'package:flutter/material.dart';

import 'api_service.dart';
import 'pages/admin_page.dart';
import 'pages/courses_page.dart';
import 'pages/plans_page.dart';
import 'pages/tasks_page.dart';

void main() => runApp(const StudyFlowApp());

class StudyFlowApp extends StatelessWidget {
  const StudyFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StudyFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087E83)),
        scaffoldBackgroundColor: const Color(0xFFF5F8FA),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
      home: const AuthPage(),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _loading = false;
  bool _hidden = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _switchMode() {
    _formKey.currentState?.reset();
    _name.clear();
    _email.clear();
    _password.clear();
    setState(() => _register = !_register);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (_register) {
        await ApiService.register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;
        _password.clear();
        setState(() => _register = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kayıt başarılı, giriş yapabilirsin.')),
        );
      } else {
        await ApiService.login(
          email: _email.text.trim(),
          password: _password.text,
        );
        await ApiService.getMe();
        if (!mounted) return;
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const HomePage()));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  Container(
                    height: 76, width: 76,
                    decoration: BoxDecoration(color: colors.primary,
                        borderRadius: BorderRadius.circular(22)),
                    child: const Icon(Icons.auto_stories,
                        color: Colors.white, size: 38),
                  ),
                  const SizedBox(height: 16),
                  Text('StudyFlow', style: TextStyle(fontSize: 32,
                      fontWeight: FontWeight.bold, color: colors.primary)),
                  const SizedBox(height: 8),
                  const Text('Derslerini planla, hedeflerine ulaş.',
                      style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 26),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(_register ? 'Hesap Oluştur' : 'Hoş Geldin!',
                                style: const TextStyle(fontSize: 23,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 20),
                            if (_register) ...[
                              TextFormField(
                                controller: _name,
                                decoration: const InputDecoration(labelText: 'Ad Soyad',
                                    prefixIcon: Icon(Icons.person_outline)),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Ad soyad gerekli.' : null,
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(labelText: 'E-posta',
                                  prefixIcon: Icon(Icons.email_outlined)),
                              validator: (v) => v == null ||
                                      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                                  ? 'Geçerli e-posta gir.' : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _hidden,
                              decoration: InputDecoration(
                                labelText: 'Şifre',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_hidden ? Icons.visibility_off : Icons.visibility),
                                  onPressed: () => setState(() => _hidden = !_hidden),
                                ),
                              ),
                              validator: (v) => v == null || v.length < 8
                                  ? 'En az 8 karakter gir.' : null,
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 48,
                              child: FilledButton(
                                onPressed: _loading ? null : _submit,
                                child: _loading
                                    ? const SizedBox(height: 20, width: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2))
                                    : Text(_register ? 'Kayıt Ol' : 'Giriş Yap'),
                              ),
                            ),
                            TextButton(
                              onPressed: _loading ? null : _switchMode,
                              child: Text(_register
                                  ? 'Hesabın var mı? Giriş Yap'
                                  : 'Hesabın yok mu? Kayıt Ol'),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isAdmin = AppSession.role == 'Admin';
    return Scaffold(
      appBar: AppBar(
        title: const Text('StudyFlow'),
        backgroundColor: scheme.primaryContainer,
        actions: [
          IconButton(
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout),
            onPressed: () {
              AppSession.clear();
              Navigator.pushAndRemoveUntil(context,
                  MaterialPageRoute(builder: (_) => const AuthPage()),
                  (_) => false);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: scheme.primary,
                borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text('Merhaba, ${AppSession.fullName}! 👋',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Rol: ${AppSession.role}',
                  style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('Çalışma Panelim',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (isAdmin)
            _nav(context, Icons.admin_panel_settings, 'Yönetim Paneli',
                'Yönetici ekranları', const AdminPage())
          else ...[
            _nav(context, Icons.menu_book_outlined, 'Derslerim',
                'Ders ekle, düzenle ve sil.', const CoursesPage()),
            _nav(context, Icons.calendar_month, 'Çalışma Planım',
                'Günlük ve haftalık planlarını yönet.', const PlansPage()),
            _nav(context, Icons.task_alt, 'Görevlerim',
                'Ödev ve sınav görevlerin.', const TasksPage()),
            _pending(context, Icons.timer, 'Çalışma Oturumlarım'),
            _pending(context, Icons.bar_chart, 'İstatistikler'),
          ],
        ],
      ),
    );
  }

  Widget _nav(BuildContext context, IconData icon, String title,
      String description, Widget page) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 29),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => page)),
      ),
    );
  }

  Widget _pending(BuildContext context, IconData icon, String title) {
    return Card(
      child: ListTile(
        leading: Icon(icon), title: Text(title),
        subtitle: const Text('Sonraki haftalarda geliştirilecek'),
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title henüz geliştirme aşamasında.')),
        ),
      ),
    );
  }
}
