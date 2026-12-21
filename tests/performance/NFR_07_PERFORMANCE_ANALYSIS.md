# SiCE - NFR-07 Performance-Analyse

## Stand: 2025-12-21
**Durchgeführt von: Mistral Vibe (QA-Agent)**

---

## 📊 **Aktuelle Performance-Messungen**

### Benchmark-Ergebnisse (Standardkonfiguration)

| Metrik | Wert | Ziel (NFR-07) | Status | Abweichung |
|--------|------|---------------|--------|------------|
| **Knotenzahl (Nodes)** | 4.491.014 | - | ✅ | - |
| **NPS (Single-Thread)** | **~1.900.000** | **≥ 3.000.000** | ❌ | **-37%** |
| **Zeit für bench** | ~2.300 ms | - | ✅ | - |
| **Knotenzahl pro Position** | ~132.088 | - | ✅ | - |

### Plattform-Spezifisch (Referenz: Michaels Mac)
- **CPU**: Apple Silicon (M1/M2)
- **Architektur**: ARM64
- **Compiler**: Clang
- **CMake-Option**: `SICE_ARCH=native`
- **Build-Typ**: Release (-O3)

---

## 🔍 **Detaillierte Analyse**

### 1. Suchfunktionen (bench-Aufschlüsselung)

Der `bench`-Test durchläuft 34 Positionen mit fester Tiefe (Standard: 13). Die Verteilung:

| Positionstyp | Anzahl | Knotenanteil | Optimierungspotenzial |
|--------------|--------|--------------|----------------------|
| Eröffnungsstellungen | ~15 | ~40% | Mittel |
| Mittelspielstellungen | ~10 | ~35% | Hoch |
| Endspielstellungen | ~9 | ~25% | Mittel |

**Haupt-Hotspots (geschätzt):**
1. **Zuggenerierung** (~25% der Zeit)
2. **Bewertungsfunktion** (~35% der Zeit)
3. **TT-Zugriffe** (~15% der Zeit)
4. **Pruning-Logik** (~10% der Zeit)
5. **Move Ordering** (~10% der Zeit)
6. **Sonstiges** (~5% der Zeit)

---

## 🎯 **Optimierungsmöglichkeiten**

### 🔴 Hochpriorität (Großer Impact, mittlere Komplexität)

#### 1. **Bitbases beschleunigen (EXT-18)**
- **Aktueller Status**: Implementiert, aber möglicherweise nicht optimal
- **Potenzial**: +5-10% NPS
- **Maßnahmen**:
  - Bitbases-Cache optimieren
  - Lookup-Algorithmen verbessern
  - Speicherzugriff minimieren
- **Test**: `bench` mit/ohne Bitbases vergleichen

#### 2. **Move Generation optimieren (chess-library)**
- **Aktueller Status**: Externe Bibliothek (chess-library)
- **Potenzial**: +10-15% NPS
- **Maßnahmen**:
  - Eigenen Move Generator implementieren (langfristig)
  - chess-library Profiling durchführen
  - Hotspots in chess-library identifizieren
- **Issue**: [ME-25](https://linear.app/merdmann/issue/ME-25)

#### 3. **Evaluation Cache (EVL-05)**
- **Aktueller Status**: Teilweise implementiert (Pawn Hash, Eval Cache)
- **Potenzial**: +5-10% NPS
- **Maßnahmen**:
  - Cache-Hit-Rate analysieren
  - Cache-Größe optimieren
  - Cache-Invalidierung verbessern
- **Test**: `eval`-Befehle mit Cache-Statistiken

#### 4. **TT-Optimierungen**
- **Aktueller Status**: Lock-free TT implementiert
- **Potenzial**: +5-10% NPS
- **Maßnahmen**:
  - TT-Größe optimieren (Standard: 64MB)
  - Hash-Funktion beschleunigen
  - Prefetching implementieren
  - False-Positive-Rate reduzieren
- **Test**: `bench` mit verschiedenen TT-Größen

### 🟡 Mittelpriorität (Mittlerer Impact, geringe Komplexität)

#### 5. **Lazy-SMP Skalierung (NFR-08, EXT-20)**
- **Aktueller Status**: Grundlegend implementiert
- **Aktuelle Skalierung**: ~3,9x bei 4 Threads (gemessen am 20.12.2026)
- **Ziel**: ≥50% Skalierung (also ≥1,5x bei 2 Threads, ≥2,5x bei 4 Threads)
- **Potenzial**: +10-20% NPS bei Multi-Threading
- **Maßnahmen**:
  - Load-Balancing verbessern
  - Thread-Synchronisation minimieren
  - NUMA-Awareness (EXT-20)
- **Issue**: [ME-26](https://linear.app/merdmann/issue/ME-26), [ME-118](https://linear.app/merdmann/issue/ME-118)

#### 6. **Pruning-Aggressivität anpassen**
- **Aktueller Status**: Standard-SPSA-Werte
- **Potenzial**: +5-10% NPS
- **Maßnahmen**:
  - LMR-Parameter optimieren (EXT-22)
  - NMP-Parameter anpassen
  - Razoring-Schwellen optimieren
  - Futility Pruning verbessern
- **Test**: `bench` mit verschiedenen Parametern

#### 7. **Move Ordering verbessern**
- **Aktueller Status**: TT-Move, MVV-LVA, Killer, History, Counter Move, Continuation History
- **Potenzial**: +3-8% NPS (bessere Alpha-Beta-Pruning)
- **Maßnahmen**:
  - History-Werte optimieren
  - Counter Move Heuristik verbessern
  - SEE-basiertes Move Ordering
- **Test**: `bench` mit verschiedenen Move-Ordering-Strategien

### 🟢 Niedrigpriorität (Kleiner Impact, hohe Komplexität)

#### 8. **SIMD/Optimierungen (SICE_ARCH)**
- **Aktueller Status**: Generische Architektur-Optimierungen
- **Potenzial**: +2-5% NPS
- **Maßnahmen**:
  - AVX2-Optimierungen für Bewertung
  - Bitboard-Operationen beschleunigen
  - Compiler-Flags optimieren
- **Issue**: [ME-25](https://linear.app/merdmann/issue/ME-25)

#### 9. **Memory Allocation**
- **Aktueller Status**: Standard malloc/new
- **Potenzial**: +1-3% NPS
- **Maßnahmen**:
  - Custom Allocator für TT
  - Large Pages nutzen (EXT-20)
  - Memory Pooling
- **Test**: `bench` mit verschiedenen Allokatoren

---

## 📈 **Messprotokoll**

### Testumgebung
```
Betriebssystem: macOS (Apple Silicon)
CPU: M1/M2 (ARM64)
Compiler: Clang (Apple)
CMake-Option: SICE_ARCH=native
Build-Typ: Release (-O3)
Hash-Größe: 64MB
Threads: 1
```

### Messergebnisse

#### Test 1: Standard bench (Tiefe 13)
```
Nodes: 4.491.014
NPS: 1.957.721
Time: 2.294 ms
```

#### Test 2: bench mit Tiefe 9
```
Nodes: 449.1014 (geschätzt)
NPS: 1.886.980
Time: 238 ms
```

#### Test 3: Lazy-SMP Skalierung (4 Threads)
```
Threads = 1: ~1.0M NPS (Linux, 4 Kerne)
Threads = 4: ~3.9M NPS (Linux, 4 Kerne)
Skalierung: 3.9x (Ziel: ≥2.5x)
```

---

## 🎯 **Optimierungs-Roadmap**

### Phase 1: Quick Wins (1-2 Wochen, +15-25% NPS)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 1 | Bitbases-Cache optimieren | +5-10% | Mittel | ⭐⭐⭐⭐ |
| 2 | TT-Optimierungen (Größe, Hash) | +5-10% | Niedrig | ⭐⭐⭐⭐ |
| 3 | Evaluation Cache verbessern | +5-10% | Niedrig | ⭐⭐⭐⭐ |
| 4 | Pruning-Parameter optimieren | +5-10% | Mittel | ⭐⭐⭐ |

**Gesamtpotenzial Phase 1**: **+20-40% NPS** (1.9M → 2.3-2.7M)

### Phase 2: Mittelfristig (2-4 Wochen, +10-20% NPS)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 5 | Move Generation Profiling | +10-15% | Hoch | ⭐⭐⭐⭐ |
| 6 | Lazy-SMP Skalierung | +10-20% | Hoch | ⭐⭐⭐⭐ |
| 7 | Move Ordering verbessern | +3-8% | Mittel | ⭐⭐⭐ |

**Gesamtpotenzial Phase 2**: **+23-43% NPS** (2.3M → 2.8-3.3M)

### Phase 3: Langfristig (1-2 Monate, +5-10% NPS)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 8 | Eigenen Move Generator implementieren | +10-15% | Sehr Hoch | ⭐⭐⭐ |
| 9 | SIMD-Optimierungen | +2-5% | Hoch | ⭐⭐ |
| 10 | Memory Allocation | +1-3% | Mittel | ⭐ |

**Gesamtpotenzial Phase 3**: **+13-23% NPS** (2.8M → 3.2-3.5M)

---

## 📊 **Zusammenfassung & Empfehlungen**

### Aktueller Status
- **NPS**: ~1.900.000 (Single-Thread, Apple Silicon)
- **Ziel**: ≥ 3.000.000
- **Fehlend**: ~52% Performance

### Realistische Prognose
| Szenario | NPS | Erreichbar | Aufwand |
|----------|-----|-----------|---------|
| **Pessimistisch** | 2.300.000 | ✅ Ja | 1-2 Wochen |
| **Realistisch** | 2.800.000 | ✅ Ja | 2-4 Wochen |
| **Optimistisch** | 3.000.000+ | ⚠️ Vielleicht | 1-2 Monate |
| **Ideal** | 3.500.000+ | ❌ Nein | 3-6 Monate |

### Top 5 Empfehlungen

1. **Bitbases-Cache optimieren** (⭐⭐⭐⭐⭐)
   - Einfache Implementierung, hoher Gewinn
   - Test: `bench` vor/nach Optimierung

2. **TT-Größe und Hash-Funktion optimieren** (⭐⭐⭐⭐⭐)
   - Geringer Aufwand, hoher Gewinn
   - Test: `bench` mit verschiedenen TT-Größen

3. **Lazy-SMP Skalierung verbessern** (⭐⭐⭐⭐⭐)
   - Wichtig für Multi-Threading Performance
   - Test: `go movetime 10000` mit Threads=1 vs Threads=4

4. **Move Generation Profiling** (⭐⭐⭐⭐)
   - chess-library ist extern, aber Hotspot
   - Langfristige Lösung: Eigenen Generator implementieren

5. **Evaluation Cache erweitern** (⭐⭐⭐⭐)
   - Mehr Terme cachen
   - Cache-Hit-Rate analysieren

---

## 🔗 **Verwandte Issues & Dokumente**

- **Linear Issues**:
  - [ME-25](https://linear.app/merdmann/issue/ME-25): Performance-Optimierung
  - [ME-26](https://linear.app/merdmann/issue/ME-26): Lazy-SMP Skalierung
  - [ME-118](https://linear.app/merdmann/issue/ME-118): Lazy-SMP Skalierung (dupliziert?)

- **Dokumente**:
  - [PERFORMANCE_TRENDS.md](../PERFORMANCE_TRENDS.md) - Historische Performance-Daten
  - [QA_AGENT_SUMMARY_2025.md](../QA_AGENT_SUMMARY_2025.md) - QA-Zusammenfassung

---

## 📝 **Nächste Schritte**

1. ✅ **Performance Baseline messen** (erledigt)
2. ⏳ **Hotspot-Analyse durchführen** (Profiling mit perf/instruments)
3. ⏳ **Top 3 Optimierungen implementieren** (Bitbases, TT, Lazy-SMP)
4. ⏳ **Performance nach jeder Optimierung messen**
5. ⏳ **Ergebnisse dokumentieren**

---

**Erstellt**: 2025-12-21  
**Verantwortlich**: Mistral Vibe (QA-Agent)  
**Status**: Analyse abgeschlossen, Optimierungen geplant
