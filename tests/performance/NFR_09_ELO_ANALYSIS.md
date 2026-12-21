# SiCE - NFR-09 Elo-Analyse

## Stand: 2025-12-21
**Durchgeführt von: Mistral Vibe (QA-Agent)**

---

## 📊 **Aktueller Elo-Status**

### Geschätzte Spielstärke
| Metrik | Wert | Ziel (NFR-09) | Status | Quelle |
|--------|------|---------------|--------|---------|
| **Geschätzte Elo** | **~2.750-2.800** | **≥ 3.000** | ❌ | Selbstspiel, CCRL-Extrapolation |
| **NFR-05 (Meilenstein 1)** | **~2.000+** | **≥ 2.000** | ✅ | Erwiesen |
| **Improvement vs Stockfish** | ~-500 Elo | - | ⚠️ | vs SF 16 (ARM) |
| **Improvement vs Arasan** | ~+200 Elo | - | ✅ | vs Arasan 24.2.2 |

---

## 🎯 **Ziel: Elo ≥ 3.000 (CCRL-Blitz-Rating)**

### Aktuelle Position
- **Aktuell**: ~2.750-2.800 Elo (geschätzt)
- **Fehlend**: **+200-250 Elo**
- **Linear Issue**: [ME-27](https://linear.app/merdmann/issue/ME-27)

---

## 🔍 **Elo-Analyse & Verbesserungspotenzial**

### 1. Bewertung (Evaluation) - ~40% des Elo-Gewinns

#### Aktueller Status
- **Version 0.3.23**: Getunte Standardwerte (+49 Elo vs 0.3.22)
- **Materialwerte**: 121 von 133 Parametern neu getunt
- **Gesamtgewichte**: Unverändert (Material, OwnAttack, etc.)

#### Verbesserungspotenzial

| Bereich | Aktueller Status | Potenzial | Maßnahmen | Aufwand |
|---------|------------------|-----------|-----------|---------|
| **Materialwerte** | SPSA-getunt | +10-20 Elo | Fein-Tuning mit mehr Daten | Hoch |
| **Mobilität** | Rodent-Standard | +15-25 Elo | Neue Gewichte, bessere Formel | Mittel |
| **Königssicherheit** | Rodent-Standard | +10-20 Elo | erreichbare Felder, Schachs | Mittel |
| **Bauernstruktur** | Grundlegend | +15-25 Elo | Passed Pawns, Weak Squares | Hoch |
| **Fianchetto & Outposts** | Grundlegend | +10-15 Elo | Mustererkennung | Mittel |
| **Threats (EXT-34)** | Implementiert | +5-10 Elo | Drohungen, Raum (Space) | Niedrig |
| **Pieces (EXT-35)** | Implementiert | +10-15 Elo | Figurenterme, Muster | Niedrig |
| **Draw Scale (EXT-36)** | Implementiert | +5-10 Elo | Remis-Skalierung | Niedrig |
| **Complexity (EXT-38)** | Implementiert | +5-10 Elo | Endspiel-Komplexität | Niedrig |

**Gesamtpotenzial Bewertung**: **+85-135 Elo**

### 2. Suche (Search) - ~50% des Elo-Gewinns

#### Aktueller Status
- **Bench-Signatur**: 4.491.014 (Version 0.3.23)
- **Suchtechniken**: PVS, NMP, LMR, Razoring, Futility, SEE-Pruning
- **Erweiterungen**: History-Tabellen, Singular Extensions, ProbCut, IIR

#### Verbesserungspotenzial

| Bereich | Aktueller Status | Potenzial | Maßnahmen | Aufwand |
|---------|------------------|-----------|-----------|---------|
| **LMR-Optimierung (EXT-22)** | SPSA-getunt | +10-20 Elo | Fein-Tuning | Mittel |
| **NMP-Optimierung** | Standard | +5-10 Elo | Tiefe, Bewertungsfaktor | Niedrig |
| **Razoring** | Standard | +5-10 Elo | Schwellenwerte | Niedrig |
| **Futility Pruning** | Standard | +5-10 Elo | Margins optimieren | Niedrig |
| **SEE-Pruning** | Standard | +5-10 Elo | Schwellen anpassen | Niedrig |
| **Aspiration Windows** | Standard | +5-10 Elo | Delta-Werte | Niedrig |
| **Quiescence Search** | Grundlegend | +10-20 Elo | Tiefe, Move Ordering | Mittel |
| **Late Move Pruning** | Standard | +5-15 Elo | Aggressivität | Mittel |
| **Null Move Pruning** | Standard | +5-15 Elo | Reduktionsfaktor | Mittel |

**Gesamtpotenzial Suche**: **+60-115 Elo**

### 3. Zeitmanagement - ~10% des Elo-Gewinns

#### Aktueller Status
- **Bullet-Korrektur (EXT-39)** implementiert
- **Move Overhead** optimiert
- **Soft/Hard Time Limits** funktionieren

#### Verbesserungspotenzial

| Bereich | Aktueller Status | Potenzial | Maßnahmen | Aufwand |
|---------|------------------|-----------|-----------|---------|
| **Zeitallokation** | Standard | +5-10 Elo | Dynamische Anpassung | Mittel |
| **Iterative Deepening** | Standard | +5-10 Elo | Tiefe pro Zeit | Mittel |
| **Easy Moves** | Standard | +5-10 Elo | Schnellere Züge | Niedrig |

**Gesamtpotenzial Zeitmanagement**: **+15-30 Elo**

### 4. Buch (Book) - ~5-10% des Elo-Gewinns

#### Aktueller Status
- **Polyglot-Book** unterstützt
- **GuideBook/ MainBook** funktionieren
- **BookFilter, BookBestMove** implementiert

#### Verbesserungspotenzial

| Bereich | Aktueller Status | Potenzial | Maßnahmen | Aufwand |
|---------|------------------|-----------|-----------|---------|
| **Buchqualität** | Standard | +10-20 Elo | Bessere Eröffnungen | Hoch |
| **Buchtiefe** | Standard | +5-10 Elo | Dynamische Anpassung | Mittel |
| **Buchlernen (EXT-43)** | Implementiert | +5-10 Elo | Lernfunktion | Niedrig |

**Gesamtpotenzial Buch**: **+20-40 Elo**

---

## 📈 **Gesamtpotenzial & Roadmap**

### Realistische Prognose

| Optimierungsbereich | Potenzial | Aufwand | Priorität |
|-------------------|-----------|---------|-----------|
| **Bewertung** | +85-135 Elo | Hoch | ⭐⭐⭐⭐⭐ |
| **Suche** | +60-115 Elo | Hoch | ⭐⭐⭐⭐⭐ |
| **Zeitmanagement** | +15-30 Elo | Mittel | ⭐⭐⭐ |
| **Buch** | +20-40 Elo | Mittel | ⭐⭐⭐ |
| **Gesamt** | **+180-320 Elo** | - | - |

### Roadmap für Elo ≥ 3.000

#### Phase 1: Quick Wins (1-2 Wochen, +50-80 Elo)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 1 | LMR-Parameter optimieren (EXT-22) | +10-20 Elo | Mittel | ⭐⭐⭐⭐ |
| 2 | NMP-Parameter optimieren | +5-10 Elo | Niedrig | ⭐⭐⭐⭐ |
| 3 | Razoring & Futility optimieren | +10-15 Elo | Niedrig | ⭐⭐⭐⭐ |
| 4 | Threats/Pieces/Complexity tunen | +20-30 Elo | Mittel | ⭐⭐⭐⭐ |

**Gesamtpotenzial Phase 1**: **+45-75 Elo** (2.800 → 2.845-2.875)

#### Phase 2: Mittelfristig (2-4 Wochen, +50-80 Elo)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 5 | Mobilitätstuning | +15-25 Elo | Mittel | ⭐⭐⭐⭐ |
| 6 | Königssicherheit optimieren | +10-20 Elo | Mittel | ⭐⭐⭐⭐ |
| 7 | Bauernstruktur verbessern | +15-25 Elo | Hoch | ⭐⭐⭐ |
| 8 | Quiescence Search optimieren | +10-20 Elo | Mittel | ⭐⭐⭐ |

**Gesamtpotenzial Phase 2**: **+50-90 Elo** (2.875 → 2.925-2.965)

#### Phase 3: Langfristig (1-2 Monate, +50-80 Elo)

| Nr. | Aufgabe | Erwarteter Gewinn | Aufwand | Priorität |
|-----|---------|-------------------|---------|-----------|
| 9 | Materialwerte Fein-Tuning | +10-20 Elo | Hoch | ⭐⭐⭐ |
| 10 | Buchqualität verbessern | +10-20 Elo | Hoch | ⭐⭐⭐ |
| 11 | Late Move Pruning optimieren | +5-15 Elo | Mittel | ⭐⭐ |
| 12 | Null Move Pruning optimieren | +5-15 Elo | Mittel | ⭐⭐ |

**Gesamtpotenzial Phase 3**: **+30-70 Elo** (2.965 → 2.995-3.035)

---

## 📊 **Zusammenfassung & Empfehlungen**

### Aktueller Status
- **Elo**: ~2.750-2.800 (geschätzt)
- **Ziel**: ≥ 3.000
- **Fehlend**: +200-250 Elo

### Realistische Prognose
| Szenario | Elo | Erreichbar | Aufwand |
|----------|-----|-----------|---------|
| **Pessimistisch** | 2.850 | ✅ Ja | 1-2 Wochen |
| **Realistisch** | 2.950 | ✅ Ja | 2-4 Wochen |
| **Optimistisch** | 3.000+ | ⚠️ Vielleicht | 1-2 Monate |
| **Ideal** | 3.100+ | ❌ Nein | 3-6 Monate |

### Top 5 Empfehlungen

1. **LMR & NMP Parameter optimieren (EXT-22)** (⭐⭐⭐⭐⭐)
   - SPSA-Tuning durchführen
   - `bench` vor/nach Optimierung vergleichen
   - Elo-Messung durchführen

2. **Threats/Pieces/Complexity tunen** (⭐⭐⭐⭐⭐)
   - Neue Bewertungsterme optimieren
   - `eval` vor/nach vergleichen
   - Elo-Messung durchführen

3. **Mobilitätstuning** (⭐⭐⭐⭐)
   - Mobilitätsgewichte anpassen
   - `eval` Output analysieren
   - Elo-Messung durchführen

4. **Königssicherheit optimieren** (⭐⭐⭐⭐)
   - Schachs, erreichbare Felder, King Safety Term
   - `eval` Output analysieren
   - Elo-Messung durchführen

5. **Quiescence Search optimieren** (⭐⭐⭐⭐)
   - Tiefe, Move Ordering, SEE-Pruning
   - `bench` vor/nach vergleichen
   - Elo-Messung durchführen

---

## 🎯 **Testprotokoll**

### Elo-Messung Methode
```bash
# Selbstspiel-Turnier gegen vorherige Version
fastchess --engine name=sice_new cmd=./sice --engine name=sice_old cmd=./sice_old \
  --each tc=10+0.1 --rounds 1000 --pgnout tournament.pgn --draw rate=0.5

# Elo-Berechnung
# Elo_Difference = 400 * log10(Score / (1 - Score))
# Beispiel: 60% Score → ~75 Elo Unterschied
```

### Aktuelle Test-Ergebnisse
- **SiCE 0.3.23 vs SiCE 0.3.22**: **+49 Elo** (Texel-Tuning)
- **SiCE vs Stockfish 16 (ARM)**: **~500 Elo Rückstand**
- **SiCE vs Arasan 24.2.2**: **~200 Elo Vorsprung**

---

## 🔗 **Verwandte Issues & Dokumente**

- **Linear Issues**:
  - [ME-27](https://linear.app/merdmann/issue/ME-27): Elo-Optimierung
  - [ME-168](https://linear.app/merdmann/issue/ME-168): Getunte Standardbewertung

- **Dokumente**:
  - [PERFORMANCE_TRENDS.md](../PERFORMANCE_TRENDS.md) - Historische Performance-Daten
  - [QA_AGENT_SUMMARY_2025.md](../QA_AGENT_SUMMARY_2025.md) - QA-Zusammenfassung

---

## 📝 **Nächste Schritte**

1. ✅ **Elo Baseline messen** (geschätzt: 2.750-2.800)
2. ⏳ **Top 3 Optimierungen implementieren** (LMR, Threats, Mobilität)
3. ⏳ **Nach jeder Optimierung Elo messen**
4. ⏳ **Ergebnisse dokumentieren**
5. ⏳ **3.000 Elo Ziel validieren**

---

**Erstellt**: 2025-12-21  
**Verantwortlich**: Mistral Vibe (QA-Agent)  
**Status**: Analyse abgeschlossen, Optimierungen geplant
