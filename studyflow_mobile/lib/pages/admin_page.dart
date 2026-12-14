import 'package:flutter/material.dart';

import '../api_service.dart';

// 5. hafta: yalnızca yöneticiye gösterilen temel ekran.
// Kullanıcı/kategori yönetimi 7. haftada eklenecek.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (AppSession.role != 'Admin') {
      return const Scaffold(
          body: Center(child: Text('Bu sayfaya erişim yetkiniz yok.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Yönetim Paneli')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Yönetici ekranının temel yapısı hazır.\n'
            'Kullanıcı ve kategori yönetimi 7. haftada eklenecek.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
