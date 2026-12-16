# 🚗 Microsoft Fabric ile Otomotiv Pazar ve Kalite Analitiği

*[English](README.md)*

**Microsoft Fabric** üzerinde, Türkiye otomobil pazarını ABD araç geri çağırma verisiyle yan yana getiren uçtan uca bir analitik çözüm.

## İş soruları

1. Türkiye'de markaların pazar payı nasıl değişiyor?
2. ABD'de en çok geri çağırma kampanyası hangi markalarda, en sık hangi parçalarda görülüyor?

## Mimari

```mermaid
flowchart LR
    N[NHTSA zip] --> P[Data Pipeline] --> B[(lh_bronze)]
    T[TÜİK Excel] -- elle yükleme --> B
    B -- PySpark --> S[(lh_silver)]
    B -- Dataflow Gen2 --> S
    S --> G[(wh_gold)] --> M[Direct Lake] --> R[Power BI]
```

| Katman | Fabric bileşeni | Ne yapıyor |
|---|---|---|
| Alım | Data Pipeline | NHTSA zip dosyasını indirip açıyor |
| Bronze | Lakehouse + PySpark | Ham geri çağırmalar Delta tablosunda (249.324 satır) |
| Silver | PySpark, Dataflow Gen2 | Tipli ve temiz veri (110.363 araç geri çağırma satırı) |
| Gold | Warehouse (T-SQL) | Yıldız şema: `dim_brand`, `dim_date`, `fact_registration`, `fact_recall` |
| Sunum | Direct Lake semantik model | DAX: Registrations, Market Share, Share Change pp, Recall Campaigns |
| Raporlama | Power BI | Türkiye pazarı sayfası, ABD kalite sayfası |

## Rapor

![Türkiye pazarı](images/turkiye_pazari.png)
![ABD geri çağırmaları](images/kalite_us.png)

## Bulgular

- Ekim 2026'da Türkiye'de kaydedilen otomobillerde Renault %14,5, TOGG %11,7, Volkswagen %11,1 paya sahip.
- İki veri setinde de bulunan 13 marka içinde 2010'dan bu yana en çok geri çağırma kampanyası Ford'da (yaklaşık 850); ardından Mercedes-Benz (yaklaşık 515) ve BMW (yaklaşık 355) geliyor.
- Bu markalarda en sık görülen parça kategorileri elektrik sistemi (yaklaşık 515) ve hava yastığı (yaklaşık 460).
- Bu markaların yıllık kampanya sayısı 2010'da yaklaşık 100 iken 2025'te yaklaşık 300'e çıktı.

Geri çağırma sayıları **satış adedine oranlanmamıştır**, bu yüzden marka kalitesi sıralaması değildir.

## Veri kaynakları ve kısıtlar

| Kaynak | İçerik |
|---|---|
| [NHTSA](https://www.nhtsa.gov/nhtsa-datasets-and-apis) | ABD geri çağırmaları, 2010 sonrası toplu dosya |
| [TÜİK](https://veriportali.tuik.gov.tr) | Türkiye'de markaya göre otomobil kayıtları |

- TÜİK verisi yıllık toplam değil, **her yıldan tek bir ay**: Aralık 2023, Aralık 2024, Aralık 2025 ve Ekim 2026. Markalar pazar payıyla karşılaştırılır; mevsimsellik yine de etkileyebilir.
- TÜİK bazı markaları "Diğer" altında toplar. Raporda bir markanın bir yılının boş olması, o marka ayrı yayımlanmamış demektir; hiç kayıt olmadığı anlamına gelmez.
- ABD geri çağırmaları Türkiye'de satılan modelleri birebir temsil etmez.

## Öğrenilenler

- NHTSA sunucusu rastgele okumayı desteklemediği için indirirken zip açılamadı. Çözüm: önce ikili kopya, sonra ikinci bir Copy aktivitesiyle açma.
- Bir geri çağırma kampanyası birçok satıra yayılıyor. Satır saymak bazı markaları aşırı şişiriyor, bu yüzden kampanyalar `DISTINCTCOUNT` ile sayılıyor.
- Etkilenen araç sayısı kampanyanın her satırında tekrar ediyor, toplanmamalı.
- İkinci bir kaynak (EPA yakıt verisi) bağlantıyı reddettiği için çıkarıldı.
- Tenant'ta GitHub entegrasyonu kapalıydı, bu yüzden kodlar repoya elle eklendi.

## Sonraki adımlar

Satır düzeyi güvenlik (RLS), deployment pipeline (Dev → Prod), zamanlanmış yenileme.

## Yazar

Taylan Tanyeri · Microsoft Certified: Fabric Analytics Engineer Associate (DP-600)
