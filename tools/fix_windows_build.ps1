# Fixes "error STL1010 ... <experimental/coroutine>" when building the audioplayers_windows plugin
# with a new Visual Studio (MSVC 14.5x / VS 2026). Newer `flutter create` templates compile every
# plugin as C++20, but audioplayers_windows still uses the old experimental coroutine header, which
# only compiles as C++17. This script switches the generated Windows project to C++17.
#
# Run from the project root (after `flutter create --platforms=windows .`):
#     powershell -ExecutionPolicy Bypass -File tools\fix_windows_build.ps1
# Then:  flutter clean ; flutter pub get ; flutter run -d windows

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$cmake = Join-Path $root 'windows\CMakeLists.txt'
if (-not (Test-Path $cmake)) {
    Write-Host "windows\CMakeLists.txt not found. Run:  flutter create --platforms=windows ."
    exit 1
}
$text = Get-Content -Raw -Path $cmake
if ($text -match 'cxx_std_17' -and $text -notmatch 'cxx_std_20') {
    Write-Host 'Already using C++17. Nothing to do.'
    exit 0
}
Copy-Item $cmake "$cmake.bak" -Force
$text = $text -replace 'cxx_std_20', 'cxx_std_17'
# plain /std:c++20 flags, if a template ever uses them
$text = $text -replace '/std:c\+\+20', '/std:c++17'
Set-Content -Path $cmake -Value $text -NoNewline
Write-Host "Patched $cmake (backup: CMakeLists.txt.bak)."

# stale CMake cache would keep the old standard
$build = Join-Path $root 'build\windows'
if (Test-Path $build) {
    Remove-Item -Recurse -Force $build
    Write-Host 'Removed build\windows so CMake reconfigures.'
}
Write-Host 'Done. Now run:  flutter run -d windows'
