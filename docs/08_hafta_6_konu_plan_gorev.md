# Hafta 6 — Konu, Görev ve Çalışma Planı

## Gerçekleştirilen işlemler
- Ders bazında konu ekleme, düzenleme, silme ve tamamlandı işaretleme eklendi.
- Konu işlemlerinde ilgili dersin giriş yapan kullanıcıya ait olması API'de kontrol edildi.
- Ödev ve sınavlar için görev CRUD API'si ve Flutter ekranları oluşturuldu.
- Günlük/haftalık görüntülenebilen tarihli çalışma planları için CRUD API'si ve Flutter ekranları oluşturuldu.
- Form alanları; boş başlık, görev türü ve saat sırası yönünden doğrulanıyor.

## Deneme adımları
1. Backend ve Flutter'ı başlat, Student hesabıyla giriş yap.
2. Derslerim > ders adına dokun > Konu Ekle, tamamlandı işaretle.
3. Görevlerim > Ödev/Sınav Ekle, düzenle, tamamlandı işaretle, sil.
4. Çalışma Planım > yeni tarih ve saat aralığı ekle, düzenle, sil.
5. Geçersiz saat aralığıyla kaydetmeyi dene; uyarı çıkmalı.

## İlgili endpoint'ler
- `/api/courses/{courseId}/topics`
- `/api/tasks`
- `/api/study-plans`

Not: Çalışma süresi hesaplama ve istatistik ekranı 7. haftada yapılacak.
