# ArtCraft Applications Suite

Модуль скачивает готовые выпуски [ArtCraft](https://getartcraft.com/apps) из GitHub Releases и проверяет SHA-256. На Linux Nix распаковывает приложения, CLI и значки. Исполняемые файлы остаются в исходном виде. Скрипты запуска задают пути к библиотекам и используют nix-ld или загрузчик glibc. На macOS модуль сохраняет подписанные `.app` и отдельно устанавливает выпущенные авторами CLI.

Доступны NixOS `x86_64-linux` и `aarch64-linux`, а также macOS `x86_64-darwin` и `aarch64-darwin`. macOS-архивы универсальные. Для лаунчера доступна команда `artcraft-launcher`. Остальные пакеты предоставляют приложение и одноимённую команду с суффиксом `-cli`.

| Приложение | Назначение | Выпуск |
| --- | --- | --- |
| ArtCraft Launcher | Менеджер приложений | [0.21.0](https://github.com/storytold/craft-launcher/releases/tag/v0.21.0) |
| PhotoCraft | Растровая графика и PSD | [0.24.6](https://github.com/storytold/photocraft/releases/tag/v0.24.6) |
| VectorCraft | Векторная графика | [0.25.3](https://github.com/storytold/vectorcraft/releases/tag/v0.25.3) |
| FilmCraft | Монтаж видео | [0.21.1](https://github.com/storytold/filmcraft/releases/tag/v0.21.1) |
| LightCraft | Обработка фотографий и RAW | [0.23.0](https://github.com/storytold/lightcraft/releases/tag/v0.23.0) |
| PdfCraft | Просмотр и редактирование PDF | [0.23.2](https://github.com/storytold/pdfcraft/releases/tag/v0.23.2) |
| EffectCraft | Анимация и композитинг | [0.26.0](https://github.com/storytold/effectcraft/releases/tag/v0.26.0) |
| DesignCraft | Вёрстка публикаций | [0.22.0](https://github.com/storytold/designcraft/releases/tag/v0.22.0) |
| WordCraft | Текстовые документы | [0.21.0](https://github.com/storytold/wordcraft/releases/tag/v0.21.0) |
| SoundCraft | Работа со звуком | [0.21.0](https://github.com/storytold/soundcraft/releases/tag/v0.21.0) |
| DeckCraft | Презентации | [0.20.0](https://github.com/storytold/deckcraft/releases/tag/v0.20.0) |
| CADCraft | САПР и черчение | [0.21.0](https://github.com/storytold/cadcraft/releases/tag/v0.21.0) |
| GridCraft | Электронные таблицы | [0.20.0](https://github.com/storytold/gridcraft/releases/tag/v0.20.0) |

## Использование

Добавьте `(import (modulesRoot + "/artcraft"))` в список `modules` файла `config.nix`. Параметры `components.artcraft.enabledPackages` позволяют отключить приложения в соответствующем слое.

```nix
((import (modulesRoot + "/artcraft")).withConfig {
  nixos.components.artcraft.enabledPackages.filmcraft = false;
  darwin.components.artcraft.enabledPackages.filmcraft = false;
})
```
