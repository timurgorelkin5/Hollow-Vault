# Сборка Hollow Vault (Windows x64)

В репозитории находится ПК-проект версии **0.12.25**. Godot 4.8-stable используется для редактора и экспорта Windows, а расширение gdext-rust использует API Godot 4.4. Для готового установщика откройте [GitHub Releases](https://github.com/timurgorelkin5/Hollow-Vault/releases/tag/v0.12.25).

## Требования

1. Windows x64.
2. [Godot 4.8-stable](https://godotengine.org/download/windows/) и соответствующие шаблоны экспорта Windows. Установите шаблоны через менеджер export templates.
3. Rust и Cargo через [rustup](https://rustup.rs/). В опубликованной ПК-сборке использовался stable-x86_64-pc-windows-gnu; потребуется MinGW-w64 с GCC для x86_64 в PATH.
4. Свободное место для импорта ресурсов Godot и сборки Rust. При первом запуске импортируются тысячи текстур и аудиофайлов.

В PowerShell, из корня репозитория:

```powershell
rustup toolchain install stable-x86_64-pc-windows-gnu
.\scripts\build-windows.ps1 -GodotExe "C:\path\to\Godot_v4.8-stable_win64_console.exe"
```

Скрипт собирает библиотеку, импортирует ресурсы и экспортирует игру через пресет Windows Desktop. Результат — `build/HollowVault.exe` и `build/vault_core.dll`. Эти два файла нужны для запуска игры. Это экспорт из исходников, а не утверждение о побайтном совпадении с официальным установщиком: версия компилятора, ресурсные импорты и шаблон экспорта могут отличаться.

Чтобы открыть проект в редакторе, можно сначала собрать библиотеку (без экспорта):

```powershell
.\scripts\build-windows.ps1 -GodotExe "C:\path\to\Godot_v4.8-stable_win64_console.exe" -ImportOnly
```

Затем откройте `project.godot` в Godot и запустите `Main.tscn`.

## Важные файлы

- `rust/Cargo.lock` закрепляет зависимости нативного ядра. Не удаляйте его для воспроизводимости.
- `vault.gdextension` ссылается на `bin/vault_core.dll`; библиотека появляется после сборки и не хранится в Git.
- `export_presets.cfg` использует установленные шаблоны Godot без абсолютных путей или секретов.
- Файл `Audio1217/palette.bin` — обязательный локальный игровой ресурс. Он намеренно включён в исходный репозиторий и экспортируется через include_filter.
- `.godot/`, `rust/target/`, `build/` и готовые исполняемые файлы исключены из Git.

Сборка NSIS установщика не является частью этого открытого скрипта. Проверенный установщик доступен отдельно в релизе.
