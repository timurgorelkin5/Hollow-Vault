# Нативные порты Hollow Vault 0.12.25 / Native PC ports

Оригинальный релиз Windows остаётся без изменений. Готовые сборки Linux и macOS доступны в [Releases](https://github.com/timurgorelkin5/Hollow-Vault/releases/tag/v0.12.25). Использованы официальный Godot 4.8-stable и неизменный исходный код Rust gdext из коммита `6420899a1012f26c97651c8872372f37e5b385ea`, API Godot 4.4 и закреплённый Cargo.lock.

Оба порта используют PCK из оригинального установленного Windows EXE. Проверены все 23 731 записи PCK и их SHA-256; 23 730 совпадают, изменён только `vault.gdextension`, чтобы указать нативные библиотеки. Это не переимпорт, не перерисовка и не эмуляция Windows.

## Linux x64

Требуется glibc 2.35+ и графический рабочий стол с OpenGL. Распакуйте архив полностью, выполните `./HollowVault` в папке игры. Не разъединяйте исполняемый файл, PCK и `bin/libvault_core.so`. Отдельная установка Godot и Rust не нужна.

На Linux проверены оригинальная игра из итогового распакованного архива, главное меню, лобби, настройки и бой с программным OpenGL (Mesa llvmpipe), а также 28 тестов Rust. При принудительном завершении тестового режима Godot сообщает о некоторых неосвобождённых объектах и ресурсах; ошибок сценариев во время игры не наблюдалось. Физические геймпады и реальное воспроизведение аудио не проверены.

### Source export on Linux

This is a rebuild guide, not a byte-identical release recipe; a full source re-import/export was not run to completion. The native Rust build and packaged original-PCK entry point were tested. Use a separate source checkout, Godot 4.8-stable + matching templates, stable Rust and the system C linker.

Append to the `[libraries]` section of `vault.gdextension`:

```ini
linux.debug.x86_64 = "res://bin/libvault_core.so"
linux.release.x86_64 = "res://bin/libvault_core.so"
```

```sh
cargo build --locked --release --manifest-path rust/Cargo.toml
mkdir -p bin build/linux/bin
cp rust/target/release/libvault_core.so bin/
```

Add a Godot export preset named `Linux x86_64` with Linux platform, x86_64 architecture, all resources, the original Windows preset's include/exclude filters (including `Audio1217/*.bin`), S3TC/BPTC textures, blank custom templates, and embed PCK disabled.

```sh
godot --headless --path . --editor --import
godot --headless --path . --export-release "Linux x86_64" build/linux/HollowVault.x86_64
cp bin/libvault_core.so build/linux/bin/
```

Keep `HollowVault.pck` next to `HollowVault.x86_64`. Preserve the original license/attribution notices. The ready-to-run release has a launcher that switches to its own directory.

## macOS (Intel / Apple Silicon)

Универсальная нативная сборка для macOS 13 Ventura или новее. Имеет локальную ad-hoc подпись; Apple notarization не выполнена. Статические проверки архитектур, зависимостей, подписи и ресурсов проведены. Физический запуск на macOS, графика, аудио и управление пока не проверены.

Source export below is a rebuild guide; these commands have not been executed on a physical Mac.

## Build from the original source on a Mac

Requirements: macOS 13 Ventura or newer, Xcode Command Line Tools (`xcode-select --install`), Rust via rustup, Godot 4.8-stable and its matching export templates. Make a separate checkout/copy of the source at the release commit so as not to change the Windows project. Run in its root:

```sh
export MACOSX_DEPLOYMENT_TARGET=13.0
rustup target add aarch64-apple-darwin x86_64-apple-darwin
cargo build --manifest-path rust/Cargo.toml --locked --release --target aarch64-apple-darwin
cargo build --manifest-path rust/Cargo.toml --locked --release --target x86_64-apple-darwin
mkdir -p bin build
lipo -create rust/target/aarch64-apple-darwin/release/libvault_core.dylib \
  rust/target/x86_64-apple-darwin/release/libvault_core.dylib -output bin/libvault_core.dylib
lipo -info bin/libvault_core.dylib
```

Keep the original Windows library declarations, adding these two lines to `[libraries]` in `vault.gdextension` (if not already there):

```ini
macos.debug = "res://bin/libvault_core.dylib"
macos.release = "res://bin/libvault_core.dylib"
```

In Godot, create a macOS export preset named **macOS Universal**. Use **universal** architecture, bundle ID `com.hollowvault.game`, version `0.12.25`, icon `Artwork/UI101/HollowVaultIcon.png`, minimum macOS 13.0 for both architectures, built-in ad-hoc signing or native Xcode codesign identity `-`, and disable library validation if using Godot's ad-hoc export mode. Notarization disabled for a local build. Use all resources, the existing Windows preset's Include filter `Audio1217/*.bin`, and the same exclusion filters plus `libvault_core.dylib` from ordinary pack resources (Godot handles GDExtension binaries separately). Preserve `project.godot`'s GL Compatibility renderer. Do not select mobile export features.

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --export-release 'macOS Universal' 'build/HollowVault.zip'
```

Unpack ZIP; app layout expected: `Contents/MacOS/HollowVault` (or the configured executable name), `Contents/Resources/HollowVault.pck` (same basename), `Contents/Frameworks/libvault_core.dylib`. Godot macOS dynamically resolves GDExtensions in `Contents/Frameworks` by filename. Use native macOS checks on the actual resulting `.app`:

```sh
lipo -info 'Hollow Vault.app/Contents/MacOS/HollowVault'
lipo -info 'Hollow Vault.app/Contents/Frameworks/libvault_core.dylib'
otool -L 'Hollow Vault.app/Contents/Frameworks/libvault_core.dylib'
nm -gU 'Hollow Vault.app/Contents/Frameworks/libvault_core.dylib' | grep gdext_rust_init
codesign --verify --deep --strict --verbose=2 'Hollow Vault.app'
open 'Hollow Vault.app'
```

Names depend on the export preset. If native signing is needed after packaging, sign the dylib first and the app second (`codesign --force --sign - <dylib>` then `codesign --force --sign - <app>`). Do not use global Gatekeeper disablement.

Source exports may serialize/reimport assets differently; for exact official Windows resource retention, use the original release PCK with only `vault.gdextension` adapted for native paths, matching the layout above. Preserve credits/licenses and Rust dependency notices. On a real Mac, test main menu, gameplay, audio, saves and physical gamepad. A Developer ID signature and Apple notarization are separate from ad-hoc signing and require the publisher's Apple credentials.
