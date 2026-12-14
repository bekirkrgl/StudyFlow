# Hafta 7 — Çalışma Oturumu, İstatistikler ve Admin

## Gerçekleştirilen işlemler
- Öğrenci çalışma süresini başlatıp bitirdiğinde oturumu API'ye kaydedebilir.
- Öğrenci geçmiş çalışma kayıtlarını görüntüleyip silebilir.
- İstatistiklerde toplam çalışma süresi, son 7 gün, oturum sayısı ve tamamlanan görevler görünür.
- Admin panelinde kullanıcıları listeleme/rol değiştirme ve kategori CRUD işlemleri bulunur.
- Admin uç noktaları `[Authorize(Roles = "Admin")]` ile korunur.
- Yerel demo admin hesabı yalnızca Development ortamında User Secrets ile oluşturulabilir.

## Yerel demo admin hesabı kurulumu
Backend klasöründe aşağıdaki komutları, kendi belirlediğin e-posta ve **en az 12 karakterlik**
benzersiz demo şifresiyle çalıştır:

```powershell
dotnet user-secrets set "DemoAdmin:Email" "admin-studyflow@example.test"
dotnet user-secrets set "DemoAdmin:Password" "BURAYA_SANA_OZEL_GUCLU_BIR_SIFRE"
```

API'yi `ASPNETCORE_ENVIRONMENT=Development` ile yeniden başlat. Demo admin yalnızca e-posta
veritabanında yoksa oluşturulur; önceden Student olarak açılmış aynı e-posta otomatik
Admin yapılmaz. Şifreyi GitHub'a veya kayda ekleme. Üretim için seed mekanizması tasarlanmamıştır.

## Testler
1. Student hesabıyla oturum başlat, en az bir dakika çalış, bitir ve kaydet.
2. Geçmiş oturumlar ve istatistiklerde değerin değiştiğini kontrol et.
3. Görev tamamla, istatistikte tamamlanan görev sayısının arttığını kontrol et.
4. Student JWT ile `/api/admin/users` isteği gönder; 403 beklenir.
5. Demo Admin hesabıyla giriş yap; kategoriyi ekle, düzenle ve sil.
6. Yönetici panelinden kullanıcıları listele. İzinli olarak bir test kullanıcısının rolünü değiştir.

## Notlar
- Oturum sayacı mobil sayfada çalışır, kayda ancak **Bitir ve Kaydet** ile dönüşür.
- JWT bellekte tutulur. Kalıcı güvenli token depolama daha sonraki iyileştirme kapsamındadır.
- İstatistikler UTC tarihlerine göre gruplandırılır; kayıtlar SQL Server'da tutulur.
