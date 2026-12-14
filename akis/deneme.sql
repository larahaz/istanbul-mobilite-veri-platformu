-- Deneme dosyası | İleri görevlerin sorgularını buraya yapıştırıp çalıştırın:
-- bash oturumlar/07/akis.sh akis/deneme.sql
-- SELECT window(zaman, '10 minutes', '5 minutes').start AS pencere,durak, count(*) AS gecis
-- FROM gecisler
-- WHERE durak = 'TAKSIM'
-- GROUP BY window(zaman, '10 minutes', '5 minutes'), durak;

SELECT count(*) AS snapshot,
       count_if(summary['added-records'] IS NOT NULL) AS satir_ekleyen
FROM lake.gold.durak_alarm.snapshots;