# StageMap

App Flutter para estudo musical em grupo: mapa visual de cenas sobre a waveform, com BPM/metrônomo.

## Status

- **Fase 0/1:** bootstrap, Hive, Riverpod, biblioteca, import local
- **Fase 2:** Studio landscape com `audio_waveforms`, play/seek e BPM
- **Fase 3:** overlay de cenas coloridas (CRUD, labels, seek)
- **Fase 3.1 (atual):** UX — range slider, landscape global, clonar/editar, details
- **Próximo:** metrônomo sincronizado com a track

## Stack

- Flutter 3.44 / Dart 3.12
- Riverpod
- Hive CE
- file_picker (import local)

## Run

```bash
flutter pub get
flutter run
```

Package: `com.stagemap.stagemap` · App name: **StageMap**
