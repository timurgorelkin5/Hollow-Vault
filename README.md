<p align="center">
  <img src="Artwork/UI101/HollowVaultIcon.png" width="112" alt="Hollow Vault">
</p>

# Hollow Vault

**Hollow Vault** — мрачный 2D action roguelike в жанре bullet hell с пиксельной графикой, процедурной генерацией подземелий и битвами с богами лавкрафтовского пантеона. Выберите одного из пяти героев, исследуйте неизведанные залы, находите оружие, осваивайте способности и сражайтесь с многофазными боссами.

**PC · Windows x64 · Linux x64 · macOS (Intel / Apple Silicon) · 0.12.25**

[Скачать игру (GitHub Releases)](https://github.com/timurgorelkin5/Hollow-Vault/releases/tag/v0.12.25) · [Скриншоты](docs/screenshots/) · [Сборка из исходников](docs/BUILD.md) · [Авторы и лицензии](docs/ASSET-CREDITS.md)

![Главное меню Hollow Vault](docs/screenshots/01-title.png)

## Особенности

- **Пять героев:** Каин, Сера, Вейл, Бран и Рен. У каждого собственный стиль боя, навыки и ультимейт.
- **Случайные подземелья:** новые маршруты, боевые комнаты, магазины, сундуки, испытания и подбор оружия в каждом забеге.
- **Динамичный бой:** уклонения, ближнее и дальнее оружие, индивидуальные механики перезарядки и зарядки, сражения с врагами и мини-боссами.
- **Боссы и Boss Rush:** многофазные схватки с существами лавкрафтовского мира и отдельный режим битв с боссами.
- **Покадровая пиксельная анимация:** персонажи, атаки, снаряды, эффекты и окружение.
- **Адаптивная музыка:** оформление локаций и боевые темы, изменяющиеся по ходу сражения.
- **Поддержка клавиатуры, мыши и геймпадов** с настройками управления.

## Скачать и запустить

Откройте [релиз v0.12.25](https://github.com/timurgorelkin5/Hollow-Vault/releases/tag/v0.12.25) и выберите сборку для вашей ОС.

| Система | Как запустить |
| --- | --- |
| Windows x64 | Скачайте `HollowVault-Setup-0.12.25.exe` и запустите установщик. |
| Linux x64 | Распакуйте `HollowVault-0.12.25-Linux-x64.tar.gz` и запустите `./HollowVault` в папке игры. Требуются glibc 2.35+ и драйверы OpenGL. |
| macOS Intel / Apple Silicon | Распакуйте `HollowVault-0.12.25-macOS-Universal.zip` и откройте `Hollow Vault.app`. Рекомендуется macOS 13 Ventura или новее. |

Устанавливать Godot или Rust отдельно не нужно. Игра для macOS имеет локальную ad-hoc подпись, но не нотарифицирована Apple; при блокировке используйте стандартное «Открыть всё равно» в системных настройках конфиденциальности и безопасности, только если доверяете источнику.

Нативные порты используют оригинальную версию 0.12.25: **23 730 из 23 731** записей PCK побайтно совпадают с Windows. Изменён только файл подключения нативного расширения. Графика, музыка, анимации, сцены и игровые механики не заменены. Linux проверен в реальном графическом запуске (меню, лобби, настройки, бой); macOS проверен статически, запуск на физическом Mac пока не проверен. Физические геймпады и аудиовывод на новых платформах ещё не проверены.

Контрольная сумма исходного установщика Windows (SHA-256): `4413BB23AE2545FA2AF1E556CCAFBE66E998CE4074D1430DDB99C07C26C40620`. Хеши портов указаны в описании релиза.

## Управление по умолчанию

| Действие | Клавиша |
| --- | --- |
| Передвижение | WASD / стрелки |
| Атака | ЛКМ |
| Уклонение | Пробел / ПКМ |
| Навык | F |
| Ультимейт | G |
| Перезарядка | R |
| Взаимодействие | E |
| Смена оружия | 1 / 2, колесо мыши |
| Карта / инвентарь | M / Tab |
| Пауза | Esc |

Раскладку можно изменить в настройках.

## Скриншоты

<table>
<tr><td><img src="docs/screenshots/02-lobby.png" alt="Убежище и герои"><br>Убежище и герои</td><td><img src="docs/screenshots/04-kain-combat.png" alt="Каин в бою"><br>Чёрная роща</td></tr>
<tr><td><img src="docs/screenshots/08-cthulhu.png" alt="Ктулху"><br>Ктулху — вторая фаза</td><td><img src="docs/screenshots/10-yog-sothoth.png" alt="Йог-Сотот"><br>Йог-Сотот — вторая фаза</td></tr>
</table>

[Все 10 скриншотов игры](docs/screenshots/README.md).

### Linux: реальный запуск 0.12.25

![Игровой процесс оригинального Hollow Vault на Linux](docs/screenshots/linux-gameplay.png)

## Исходный проект

Hollow Vault создан на Godot с нативным игровым ядром на Rust (GDExtension). Репозиторий содержит игровые сцены, скрипты, ресурсы, исходный код ядра и инструкция по сборке ПК-версии; не содержит готовых исполняемых файлов, закрытых ключей, игровых сохранений и локальных кэшей.

- `project.godot`, `Main.tscn`, `*.gd` — проект Godot, игровая логика и интерфейс.
- `rust/` — нативное ядро, Cargo.lock и Cargo.toml.
- `Artwork/` — спрайты, анимации, окружение и интерфейс.
- `Audio113/`, `Audio1217/`, `Threshold/` — аудиоресурсы и ресурсы меню.
- `scripts/` — скрипт сборки Windows.
- `docs/` — документация, скриншоты и атрибуция.

## English summary

Hollow Vault is a 2D pixel-art, room-based action roguelike with bullet-hell combat, five playable heroes, randomized dungeon runs, loot, character abilities, multi-phase bosses and a separate Boss Rush mode. The original Windows PC project is built with Godot and Rust. Native Linux x64 and macOS universal (Intel and Apple Silicon) binaries are available alongside the Windows installer. macOS has been statically verified but not run on a physical Mac. Download from [GitHub Releases](https://github.com/timurgorelkin5/Hollow-Vault/releases/tag/v0.12.25).

Для дополнительной технической информации о портах см. [сборку Linux и macOS](docs/PORTS.md).

## Права и атрибуция

Авторы сторонних звуков и лицензии указаны в [VOICE_CREDITS.txt](VOICE_CREDITS.txt) и [документации об ассетах](docs/ASSET-CREDITS.md). Извещения Godot и его компонентов находятся в [docs/Engine-Notices.txt](docs/Engine-Notices.txt). Публичная видимость исходников сама по себе не предоставляет разрешения на их свободное распространение или переработку; отдельная лицензия проекта пока не назначена.
