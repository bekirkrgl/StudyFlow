# 9. hafta — Teslim provası

Proje kökünde .\tools\Build-Demo.ps1 çalıştır. Üretilen APK yolunu ve özetini not et.
Emülatör için API adresi 10.0.2.2:5080. USB ile fiziksel cihazda denemek istersen
.\tools\Build-Demo.ps1 -Api http://127.0.0.1:5080 ile ayrı APK oluştur ve bağlı tek cihazda
adb reverse tcp:5080 tcp:5080 çalıştır. Telefon sürümünü emülatör testiyle karıştırma.

## Temiz kurulum

Yeni bir sanal Android cihaz aç. flutter devices çıktısındaki kimlikle çalıştır.

```powershell
.\tools\Install-Demo.ps1 -Device emulator-5554 -Apk "APK dosyasının tam yolu"
```

Aynı cihazda uygulama varsa kurucu durur. Eski uygulama ve SQL Server verileri silinmez.
Bu işlem istemciyi temiz kurar. Test APK’sı API olmadan çevrim içi özellikleri çalıştıramaz.

## Sunum ve test kaydı
- [ ] Cihaz, tarih, APK özeti, test sonucu kaydedildi.
- [ ] Şifre görünürken form değişiminde yeniden maskelendi.
- [ ] Öğrenci giriş yaptı, ders ve konu ekledi, görev tamamladı, çalışma kaydetti, istatistikleri kontrol etti.
- [ ] Çıkıştan sonra geri tuşu öğrenci ekranını açmadı.
- [ ] Yönetici kullanıcı listesini gördü, deneme kategorisini ekledi, düzenledi ve sildi.
- [ ] GitHub, Drive bağlantıları ve teslim raporu kontrol edildi. Kayıtta kişisel veriler gizlendi.
