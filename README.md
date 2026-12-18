# android-sdk-termux

预打包的 **Android SDK + NDK + CMake** 合集，面向 **Termux (aarch64-linux-android)** 环境，无需手动下载、配置、修补，解压即用。

## 包含内容

| 组件 | 版本 | 路径 |
|------|------|------|
| Android SDK | 37.0.0 | `build-tools/37.0.0/`, `platform-tools/` 等 |
| Android NDK | r27 (27.0.12077973) | `ndk/27.0.12077973/` |
| Android NDK | r28 (28.0.13004108) | `ndk/28.0.13004108/` |
| Android NDK | r29 (29.0.14206865) | `ndk/29.0.14206865/` |
| Android NDK | r30 (30.0.16248370) | `ndk/30.0.16248370/` |
| CMake | 3.22.1 | `cmake/3.22.1/` |
| CMake | 3.31.6 | `cmake/3.31.6/` |
| Platforms | android-34 / 35 / 36 | `platforms/android-{34,35,36}/` |

> 所有组件均为 **aarch64-linux-android** 架构，由 [HomuHomu833](https://github.com/HomuHomu833) 的 custom 仓库交叉编译提供。

## 下载

从 [Releases](../../releases/tag/android-sdk-termux) 下载最新包：

