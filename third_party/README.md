# third_party

`audioplayers_windows` is audioplayers_windows 4.4.1 (upstream, BSD-3) with ONE change in `windows/CMakeLists.txt`:
the plugin is compiled as C++17 instead of C++20. This avoids
`error STL1010 ... include <coroutine> instead of <experimental/coroutine>` on machines that have
Visual Studio 18 together with Windows SDK 10.0.19041. It is wired in through `dependency_overrides` in `pubspec.yaml`.
