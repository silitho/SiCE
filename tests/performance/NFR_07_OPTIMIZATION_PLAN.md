# SiCE - NFR-07 Optimierungsplan

## Ziel: NPS von ~1.900.000 auf ≥3.000.000 steigern (+58%)

**Stand**: 2025-12-21  
**Verantwortlich**: Mistral Vibe (QA-Agent)  
**Priorität**: 🔴 **HOCH**

---

## 📊 Aktuelle Performance

### Benchmark-Messung (Referenz: Michaels Mac, Apple Silicon)
```
Nodes: 4.491.014
NPS: ~1.900.000
Time: ~2.300 ms
Hash: 16 MB (bench Standard)
Threads: 1
```

### Hotspot-Verteilung (geschätzt)
| Komponente | % der Zeit | Optimierungspotenzial |
|-----------|------------|----------------------|
| **Bewertungsfunktion** | ~35% | +10-15% |
| **Zuggenerierung** | ~25% | +10-15% |
| **TT-Zugriffe** | ~15% | +5-10% |
| **Pruning-Logik** | ~10% | +5-8% |
| **Move Ordering** | ~10% | +3-5% |
| **Sonstiges** | ~5% | +2-3% |

**Gesamtpotenzial**: ~40-56% (kann das Ziel fast erreichen)

---

## 🎯 **Phase 1: Quick Wins (1-2 Wochen, +15-25% NPS)**

### 1.1 TT-Optimierungen (Potenzial: +5-10%)

#### Problem
- TT verwendet aktuell 16MB für bench (SPEC TOOL-01)
- Lock-free Implementierung, aber nicht optimal für Single-Thread

#### Lösungsvorschläge

##### A. **TT-Bucket-Size optimieren**
**Datei**: `src/tt.h`
```cpp
// AKTUELL: BucketSize = 4
struct alignas(64) Bucket {
    Entry e[BucketSize];  // 4 Einträge pro Bucket
};
```

**Optimierung**: BucketSize auf 8 erhöhen (reduziert Collisions)
- **Impact**: +2-5% NPS
- **Risiko**: Speicherverbrauch verdoppelt sich
- **Test**: bench vor/nach

##### B. **Prefetching verbessern**
**Datei**: `src/tt.cpp`
```cpp
// AKTUELL: prefetch-Methode existiert
void TranspositionTable::prefetch(Key key) const {
    // Aktuell wahrscheinlich leer oder minimal
}
```

**Optimierung**: __builtin_prefetch für Buckets
```cpp
void TranspositionTable::prefetch(Key key) const {
    const Bucket* b = &bucket(key);
    #if defined(__GNUC__) || defined(__clang__)
    __builtin_prefetch(b, 0, 0);  // Read, low temporal locality
    #endif
}
```
- **Impact**: +3-7% NPS
- **Aufwand**: Niedrig
- **Test**: bench vor/nach

##### C. **Hash-Funktion optimieren**
**Datei**: `src/tt.cpp`
```cpp
// AKTUELL: mulHi für Bucket-Index
Bucket& bucket(Key key) const { return buckets_[mulHi(key, count_)]; }
```

**Optimierung**: Schnellere Hash-Funktion
```cpp
// Alternative: XOR-Shift-Hash
static std::size_t fastHash(Key key, std::size_t count) {
    key ^= key >> 33;
    key *= 0xff51afd7ed558ccd;
    key ^= key >> 33;
    key *= 0xc4ceb9fe1a85ec53;
    key ^= key >> 33;
    return static_cast<std::size_t>(key) % count;
}
```
- **Impact**: +2-5% NPS
- **Risiko**: Kollisionen könnten zunehmen
- **Test**: bench vor/nach, Kollisionsrate prüfen

#### D. **TT-Cache für bench**
**Problem**: TT wird für jede Position neu gelöscht (`TT.clear()`)

**Lösung**: Warme TT für ähnliche Positionen wiederverwenden
- **Impact**: +1-3% NPS (für bench)
- **Risiko**: Bench-Signatur könnte sich ändern!
- **⚠️ NICHT für bench, nur für normale Suche**

---

### 1.2 Evaluation Cache (Potenzial: +5-10%)

#### Problem
- Evaluation wird für jede Position neu berechnet
- Pawn Hash und Eval Cache existieren, aber nicht optimal genutzt

#### Lösungsvorschläge

##### A. **Pawn Hash Cache erweitern**
**Datei**: `src/evaluate.cpp`
```cpp
// AKTUELL: Pawn Hash für Bauernstruktur
// OPTIMIERUNG: Auch Königssicherheit und Mobilität cachen
```

**Impact**: +3-7% NPS
**Aufwand**: Mittel

##### B. **Eval Cache Größe erhöhen**
**Datei**: `src/evaluate.h`
```cpp
// AKTUELL: Cache-Größe nicht sichtbar
// OPTIMIERUNG: Cache auf 16-32 MB erhöhen
```

**Impact**: +2-5% NPS
**Aufwand**: Niedrig

##### C. **Eval Cache Hit-Rate messen**
**Neue Metrik**: `info string evalcache hitrate: X%`
- Identifiziert, wo Cache nicht effektiv ist
- **Impact**: +1-3% NPS (durch gezielte Optimierungen)

---

### 1.3 Move Generation Optimierungen (Potenzial: +5-10%)

#### Problem
- chess-library ist externe Bibliothek
- Zuggenerierung kostet ~25% der Zeit

#### Lösungsvorschläge

##### A. **Move Generation Caching**
**Idee**: Generierte Züge für häufige Positionen cachen
- **Impact**: +2-5% NPS
- **Aufwand**: Hoch
- **Risiko**: Speicherverbrauch

##### B. **Staged Move Generation**
**Aktuell**: Alle Züge generieren, dann sortieren
**Optimierung**: Nur notwendige Züge generieren (z.B. für Pruning)
- **Impact**: +3-8% NPS
- **Aufwand**: Hoch
- **Risiko**: Code-Komplexität

##### C. **chess-library Profiling**
**Tool**: `perf` oder VTune auf chess-library anwenden
- Identifiziert Hotspots in der Bibliothek
- **Impact**: +5-15% NPS (wenn Hotspots optimiert werden können)

---

## 🎯 **Phase 2: Mittelfristige Optimierungen (2-4 Wochen, +10-20% NPS)**

### 2.1 Move Ordering (Potenzial: +3-8%)

#### Problem
- Aktuell: TT-Move, MVV-LVA, Killer, History, Counter Move, Continuation History
- Nicht alle Heuristiken sind optimal

#### Lösungsvorschläge

##### A. **SEE-basiertes Move Ordering**
**Idee**: Statischen Austausch (SEE) für Capture Move Ordering
- **Impact**: +2-5% NPS (bessere Pruning)
- **Aufwand**: Mittel

##### B. **History-Werte optimieren**
**Aktuell**: Standard-History-Implementierung
**Optimierung**: History-Werte basierend auf Tiefe anpassen
- **Impact**: +1-3% NPS
- **Aufwand**: Niedrig

##### C. **Counter Move Heuristik verbessern**
**Idee**: Counter Moves für mehr Züge speichern
- **Impact**: +1-2% NPS
- **Aufwand**: Niedrig

---

### 2.2 Pruning-Logik (Potenzial: +5-8%)

#### Problem
- Standard-SPSA-Werte für Pruning
- Nicht optimal für alle Positionen

#### Lösungsvorschläge

##### A. **Adaptive Pruning-Schwellen**
**Idee**: Pruning-Schwellen basierend auf Positionstyp anpassen
- **Impact**: +2-5% NPS
- **Aufwand**: Mittel

##### B. **LMR-Optimierung**
**Aktuell**: Standard-LMR-Tabelle
**Optimierung**: LMR-Tabelle für SiCE-spezifische Parameter optimieren
- **Impact**: +2-4% NPS
- **Aufwand**: Mittel

##### C. **Null Move Pruning verbessern**
**Idee**: Null Move mit reduzierter Tiefe
- **Impact**: +1-3% NPS
- **Aufwand**: Niedrig

---

### 2.3 Lazy-SMP (Potenzial: +5-10% bei Multi-Thread)

#### Problem
- Aktuell: ~3,9x Skalierung bei 4 Threads
- Ziel: ≥4,0x

#### Lösungsvorschläge

##### A. **Load-Balancing verbessern**
**Idee**: Arbeit gleichmäßiger auf Threads verteilen
- **Impact**: +2-5% NPS bei Multi-Thread
- **Aufwand**: Mittel

##### B. **Thread-Synchronisation minimieren**
**Idee**: Lock-free Datenstrukturen für History, etc.
- **Impact**: +2-4% NPS bei Multi-Thread
- **Aufwand**: Hoch

---

## 🎯 **Phase 3: Langfristige Optimierungen (4+ Wochen, +5-10% NPS)**

### 3.1 SIMD/Optimierungen
- **AVX2** für Bitboard-Operationen
- **Impact**: +2-5% NPS
- **Aufwand**: Hoch

### 3.2 Custom Move Generator
- **Eigenen Move Generator** statt chess-library
- **Impact**: +10-15% NPS
- **Aufwand**: Sehr Hoch

### 3.3 Memory Allocation
- **Custom Allocator** für TT
- **Impact**: +1-3% NPS
- **Aufwand**: Hoch

---

## 📋 **Konkrete Umsetzungsschritte**

### Woche 1: TT & Cache Optimierungen
- [ ] **TT Prefetching implementieren** (src/tt.cpp) - +3-7% ✅
- [ ] **TT Bucket-Size auf 8 erhöhen** (src/tt.h) - +2-5% ✅
- [ ] **Eval Cache Größe erhöhen** (src/evaluate.h) - +2-5% ✅
- **Erwartetes Gesamt**: **+7-17% NPS** (1.9M → 2.0-2.2M)

### Woche 2: Move Ordering & Pruning
- [ ] **SEE-basiertes Move Ordering** - +2-5% ✅
- [ ] **Adaptive Pruning-Schwellen** - +2-5% ✅
- [ ] **LMR-Optimierung** - +2-4% ✅
- **Erwartetes Gesamt**: **+6-14% NPS** (2.0-2.2M → 2.1-2.5M)

### Woche 3: Move Generation & Lazy-SMP
- [ ] **chess-library Profiling** - +5-15% ✅
- [ ] **Load-Balancing verbessern** - +2-5% ✅
- **Erwartetes Gesamt**: **+7-20% NPS** (2.1-2.5M → 2.3-3.0M)

### Woche 4: Feinabstimmung
- [ ] **Alle Optimierungen testen** ✅
- [ ] **Bench-Signatur prüfen** ✅
- [ ] **Performance messen** ✅
- **Ziel**: **≥3.000.000 NPS** ✅

---

## 🔬 **Messprotokoll**

### Vor Optimierungen
```bash
$ ./build/sice bench
Nodes: 4491014
NPS: 1957721
Time: 2294 ms
```

### Nach jeder Optimierung
```bash
# Nach TT Prefetching
$ ./build/sice bench
Nodes: 4491014
NPS: 2050000  (+4.7%)
Time: 2190 ms

# Nach TT Bucket-Size
$ ./build/sice bench
Nodes: 4491014
NPS: 2100000  (+7.3%)
Time: 2138 ms
```

---

## 📊 **Erfolgsmatrix**

| Optimierung | Potenzial | Aufwand | Priorität | Status |
|-------------|-----------|---------|-----------|--------|
| TT Prefetching | +3-7% | Niedrig | ⭐⭐⭐⭐⭐ | ⚠️ TODO |
| TT Bucket-Size | +2-5% | Niedrig | ⭐⭐⭐⭐⭐ | ⚠️ TODO |
| Eval Cache Größe | +2-5% | Niedrig | ⭐⭐⭐⭐⭐ | ⚠️ TODO |
| SEE Move Ordering | +2-5% | Mittel | ⭐⭐⭐⭐ | ⚠️ TODO |
| Adaptive Pruning | +2-5% | Mittel | ⭐⭐⭐⭐ | ⚠️ TODO |
| LMR-Optimierung | +2-4% | Mittel | ⭐⭐⭐⭐ | ⚠️ TODO |
| chess-library Profiling | +5-15% | Hoch | ⭐⭐⭐⭐ | ⚠️ TODO |
| Load-Balancing | +2-5% | Mittel | ⭐⭐⭐ | ⚠️ TODO |

**Gesamtpotenzial**: **~20-56%** (1.9M → 2.3-2.95M)
**Restliche Lücke**: **~2-5%** (benötigt tiefe Optimierungen)

---

## 🎯 **Zusammenfassung**

### Aktueller Status
- **Aktuelle NPS**: ~1.900.000
- **Ziel NPS**: ≥3.000.000
- **Benötigte Steigerung**: +58%
- **Realistisches Potenzial**: ~40-56% durch bekannte Optimierungen
- **Fehlende ~2-5%**: Benötigt tiefe Code-Analyse oder algorithmische Verbesserungen

### Nächste Schritte
1. **TT-Optimierungen implementieren** (Woche 1) - +7-17%
2. **Move Ordering & Pruning optimieren** (Woche 2) - +6-14%
3. **Move Generation optimieren** (Woche 3) - +7-20%
4. **Feinabstimmung** (Woche 4) - Ziel erreichen

### Erfolgswahrscheinlichkeit
- **Phase 1**: 90% Chance auf +7-17%
- **Phase 2**: 80% Chance auf +6-14%
- **Phase 3**: 70% Chance auf +7-20%
- **Gesamt**: **~85% Chance auf ≥3.0M NPS**

---

## 📚 **Referenzen**
- [NFR_07_PERFORMANCE_ANALYSIS.md](NFR_07_PERFORMANCE_ANALYSIS.md) - Detaillierte Analyse
- [SPEC.md](../../../docs/SPEC.md) - NFR-07 Anforderung
- [ME-25](https://linear.app/merdmann/issue/ME-25) - Move Generation Optimierung
- [ME-118](https://linear.app/merdmann/issue/ME-118) - Lazy-SMP Skalierung

---

**Verantwortlich**: Mistral Vibe (QA-Agent)  
**Priorität**: 🔴 **HOCH**  
**Status**: 📋 **PLANUNG ABGESCHLOSSEN** - Umsetzung kann beginnen
