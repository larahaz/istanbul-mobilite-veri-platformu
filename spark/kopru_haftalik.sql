-- Oturum 6 | Ödev: bir hafta önceyle karşılaştırma
-- Bu dosyayı siz dolduruyorsunuz. Çalıştırma, terminalde depo kökünden:
--   bash oturumlar/06/spark.sh -f spark/kopru_haftalik.sql
-- Dosya kendi başına çalışır: ikinci kez çalıştığında aynı tabloyu verir.

-- Adım 1. lake.gold.kopru_haftalik tablosu
-- Kaynak: lake.gold.kopru_saatlik. Her köprü, gün ve saat için bir satır. Kolonlar:
--   kopru, tarih, saat, ort_arac  kaynak tablodaki gibi
--   gecen_hafta                   aynı köprüde, 7 gün önce, aynı saatteki ort_arac
--   fark                          ort_arac - gecen_hafta, bir ondalıkla
-- 7 gün önceki satırı olmayan satırlar tabloya girmez.
CREATE OR REPLACE TABLE lake.gold.kopru_haftalik
USING iceberg
AS
SELECT b.kopru, b.tarih, b.saat, b.ort_arac,
 g.ort_arac AS gecen_hafta,
 (b.ort_arac-g.ort_arac) AS fark
FROM lake.gold.kopru_saatlik b
JOIN lake.gold.kopru_saatlik g
 ON b.kopru=g.kopru AND b.saat=g.saat AND g.tarih=date_sub(b.tarih,7);

-- Adım 2. Bakım ekibinin sorusu: gece 03.00'te trafiği haftadan haftaya en çok oynayan köprü
-- Her köprü için saat 3 satırlarında fark'ın mutlak değerinin ortalaması (abs), büyükten küçüğe.
    SELECT kopru, round(avg(abs(fark)), 1) AS ort_oynama
    FROM lake.gold.kopru_haftalik h
    WHERE h.saat=3
    GROUP BY kopru
    ORDER BY ort_oynama DESC;

-- Performans notu. Her sorunun altındaki Cevap satırını doldurun; satırlar -- ile başlar.
-- 1. Spark Adım 1'deki join için hangi stratejiyi seçti? Planın hangi satırında gördünüz, neden bu stratejiyi seçti?
-- Cevap: BroadcastHashJoin seçmiş. Birleştirilen tablolardan biri 10Mb altında ise spark Broadcastjoin seçer çünkü en hızlı yol budur.
-- Physical Plan sonucunda BroadcastHashJoin ve BroadcastExchange adımı görünüyor. +- BroadcastHashJoin [kopru#7, saat#9, date_sub(tarih#8, 7)], [kopru#13, saat#15, tarih#14], Inner, BuildRight, false

-- 2. lake.gold.kopru_haftalik kaç dosyadan oluşuyor? Bu tabloya partition ekler miydiniz? Neden?
-- Cevap: 1 dosyadan oluyşuyor ve boyutu 276.7 kb. Tabloya partition eklemezdim çünkü boyutu çok küçük. 
-- Iceberg 512Mba kadar doldurur dosyaları dolayısıyla bunun üzerindeki veri için partition uygun olur. 
-- Küçük boyutlar için partition oluşturmak okuma maliyetlerine neden olur. Yani gecikme yaşanır.(Bu benim anladığım)

-- 3. Adım 2'nin sonucuna göre bakım ekibi geçen haftanın gece trafiğine hangi köprüde en az güvenebilir?
-- Cevap: Yavuz Sultan Selim Köprüsü  ort_oynama: 13.1 çıktı. Fark en fazla burada.Bu durumda trafik akışı dengesiz.
-- Geçmiş haftanın verisine bakarak planmaya yapmaya uygun değil. Oynama çok fazla. 