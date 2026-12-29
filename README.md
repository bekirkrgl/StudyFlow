# StudyFlow

StudyFlow, üniversite öğrencilerinin derslerini, çalışma planlarını ve akademik görevlerini tek bir uygulama üzerinden yönetebilmelerini amaçlayan bir mobil uygulama projesidir.

## Kullanılan Teknolojiler

- Flutter / Dart
- ASP.NET Core Web API (C#)
- Microsoft SQL Server
- Entity Framework Core
- JWT
- Swagger

## Proje Geliştirme Süreci

Proje, iOS 1 dersi kapsamında 9 haftalık geliştirme planına göre yürütülmektedir.

### 1. Hafta — Proje Analizi ve Planlama

- Projenin amacı, kapsamı ve hedef kullanıcıları belirlendi.
- Fonksiyonel ve fonksiyonel olmayan gereksinimler hazırlandı.
- Teknolojiler ve sistem mimarisi planlandı.

### 2. Hafta — Veritabanı ve Backend Altyapısı

- Veritabanı tabloları ve ilişkileri tasarlandı; ER diyagramı hazırlandı.
- ASP.NET Core Web API, SQL Server ve Entity Framework Core altyapısı kuruldu.

### 3. Hafta — Kullanıcı Yönetimi ve Ders API

- Kayıt, giriş, JWT kimlik doğrulaması ve Student/Admin rolleri eklendi.
- Ders CRUD API uç noktaları ve Swagger testleri hazırlandı.

### 4. Hafta — Flutter Temel Ekranları

- Flutter projesinde giriş, kayıt ve ana sayfa oluşturuldu.
- Mobil uygulamanın ASP.NET Core API ile bağlantısı yapılandırıldı.

### 5. Hafta — Mobil Ders Yönetimi

- Dersleri listeleme, ekleme, güncelleme ve silme ekranları oluşturuldu.
- Form doğrulaması, silme onayı ve rol bazlı menü yapısı eklendi.

### 6. Hafta — Konu, Görev ve Çalışma Planı

- Ders konularını ekleme, düzenleme, tamamlama ve silme işlemleri eklendi.
- Ödev/sınav görevleri ve tarih-saatli çalışma planları geliştirildi.

### 7. Hafta — Çalışma Oturumları, İstatistikler ve Yönetim

- Çalışma süresi sayacı, oturum geçmişi ve istatistik ekranı eklendi.
- Yönetici için kullanıcı rolü ve kategori yönetimi geliştirildi.

Geliştirme belgeleri `docs` klasöründe, backend kodları `studyflow_api` ve mobil uygulama kodları `studyflow_mobile` klasöründe bulunmaktadır.

## Haftalık Çalışma Videoları

Haftalık geliştirme anlatımları Google Drive üzerinden paylaşılmaktadır.

- **1. Hafta:** [Proje Analizi ve Planlama - Video](https://drive.google.com/file/d/1zV8Li6RIh7r16SfQvDXrx6EUtd642gek/view?usp=drive_link)
- **2. Hafta:** [Veritabanı Tasarımı ve Backend Başlangıcı - Video](https://drive.google.com/file/d/1RMDcEYySwu7N-NEU8aeKU9eCZXTy2Hm5/view?usp=drive_link)
- **3. Hafta:** [Kullanıcı Yönetimi, JWT ve Ders API - Video](https://drive.google.com/file/d/1ce4oCbDAxXPkObX-oyyjZaTrDeuZ3ces/view?usp=drive_link)
- **4. Hafta:** [Flutter Temel Ekranlar ve API Bağlantısı - Video](https://drive.google.com/file/d/15ntqn4gZI1DVdB-THHLeb13totEljUYz/view?usp=drive_link)
- **5. Hafta:** [Mobil Ders Yönetimi - Video](https://drive.google.com/file/d/1JEhzm3tXszvYxMB0Oa7mcBkUfh3QRndM/view?usp=drive_link)
- **6. Hafta:** [Konu, Görev ve Çalışma Planı - Video](https://drive.google.com/file/d/1I20mq0uKMdMv5KxH_cNsjQ6p6bfZ7oqT/view?usp=drive_link)
- **7. Hafta:** [Çalışma Oturumları, İstatistikler ve Yönetici Paneli - Video](https://drive.google.com/file/d/1e_jRKbjzYB_vS56WeZgsYxWOBHETBJe0/view?usp=drive_link)

## 8. Hafta — Kurulum ve testler

Windows, SQL Server, .NET 9 SDK, EF Core 9 araçları, Flutter ve Android SDK gerekir.
PowerShell kullanarak proje kökünden başla. Flutter sürümünü `flutter --version` ile kontrol et.
Geliştirme ortamında kullanılan Flutter sürümü 3.47.9, Dart sürümü 3.13.7.

### API

```powershell
Set-Location studyflow_api
dotnet restore
$env:ASPNETCORE_ENVIRONMENT = "Development"
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=localhost;Database=StudyFlowDB;Trusted_Connection=True;Encrypt=True;TrustServerCertificate=True"
# Yalnızca ilk kurulumda, mevcut JWT anahtarını değiştirme.
$key = New-Object byte[] 48
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($key)
dotnet user-secrets set "Jwt:Key" ([Convert]::ToBase64String($key)) | Out-Null
Remove-Variable key
dotnet ef database update --context StudyFlowDbContext
dotnet run --no-launch-profile --urls http://localhost:5080
```

`dotnet ef` yüklü değilse `dotnet tool install --global dotnet-ef --version "9.*"`.
API çalışırken [Swagger](http://localhost:5080/swagger) üzerinden kontrol edilebilir.
Yönetici kurulumu için [7. hafta notlarına](docs/09_hafta_7_oturum_istatistik_yonetim.md) bak.
Test hesapları ve anahtarları depoya ekleme. Yerel HTTP sadece geliştirme içindir.

### Mobil uygulama

İkinci terminali proje kökünde aç. Android emülatörü çalışır durumda olmalı.

```powershell
Set-Location studyflow_mobile
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5080
```

Adresin sonunda eğik çizgi kullanma. Android emülatörü varsayılan olarak 10.0.2.2 üzerinden ana makineye ulaşır.
[8. hafta kontrol listesi](docs/10_testler.md) veri filtreleri, form ve erişim kontrollerini içerir.

## 9. Hafta — Android test APK’sı

Proje kökünde PowerShell ile `.\tools\Build-Demo.ps1` çalıştırılır.
Uygulama önce analiz ve testlerden geçer. Komut, APK ve SHA-256 özetini Downloads altında yeni bir klasöre yazar.
Android emülatörü için yerel API ve SQL Server çalışmalıdır. Bu sürüm debug imzalıdır.
Temiz kurulum adımları ve sunum sırası [final listesinde](docs/11_final.md).
