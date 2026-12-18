# termux-android-sdk

预打包的 **Android SDK + NDK + CMake** 合集，面向 **Termux (aarch64-linux-android)** 环境，无需手动下载、配置、修补，解压即用。

## 包含内容

| 组件 | 版本 | 路径 |
|------|------|------|
| Android SDK (build-tools) | 35.0.1 / 36.1.0 / 37.0.0 | `build-tools/{35.0.1,36.1.0,37.0.0}/` |
| Android SDK (platform-tools) | 37.0.0 | `platform-tools/` |
| Android NDK | r27 (27.0.12077973) | `ndk/27.0.12077973/` |
| Android NDK | r28 (28.0.13004108) | `ndk/28.0.13004108/` |
| Android NDK | r29 (29.0.14206865) | `ndk/29.0.14206865/` |
| Android NDK | r30 (30.0.16248370) | `ndk/30.0.16248370/` |
| CMake | 3.22.1 | `cmake/3.22.1/` |
| CMake | 3.31.6 | `cmake/3.31.6/` |
| Platforms | android-34 / 35 / 36 | `platforms/android-{34,35,36}/` |

> - 所有组件均为 **aarch64-linux-android** 架构，由 [HomuHomu833](https://github.com/HomuHomu833) 的 custom 仓库交叉编译提供。
> - build-tools 每个大版本保留一个：**35.0.1 / 36.1.0 / 37.0.0**（37.0.0 为主版本，`aapt2FromMavenOverride` 默认指向它）。

## 快速安装（推荐）

一行命令完成全部安装（SDK + NDK + CMake + OpenJDK 17/21 + Gradle 配置）：

```bash
bash <(wget -qO- https://raw.githubusercontent.com/linkedcpu/termux-android-sdk/main/install.sh)
```

或下载后执行：

```bash
wget https://raw.githubusercontent.com/linkedcpu/termux-android-sdk/main/install.sh
bash install.sh
```

安装完成后执行：

```bash
source ~/.bashrc
```

### 脚本自动完成

- 安装依赖：`zstd`、`wget`、`openjdk-17`、`openjdk-21`
- 下载（支持 `wget -c` **断点续传**）并校验 SHA256
- 解压 SDK 到 `~/android-sdk`（通过 `.installed_ok` 标记文件实现**幂等**，已解压则跳过）
- 配置环境变量（`ANDROID_HOME`、`ANDROID_SDK_ROOT`、`PATH`）
- 配置 Java 切换函数（`jdk17` / `jdk21`，默认 21）
- 写入 `~/.gradle/gradle.properties` 的 `aapt2FromMavenOverride`

### 幂等与断点续传

脚本可安全重复运行，不会重复下载或重复解压：

- **下载**：本地已有完整包（SHA256 匹配）则跳过下载；不完整则用 `wget -c` 断点续传
- **解压**：解压完成后写入 `~/android-sdk/.installed_ok` 标记文件（单行原子写入）；存在标记则跳过解压
- **环境变量**：通过 `# >>> android-sdk-termux >>>` / `# <<< android-sdk-termux <<<` 标记块管理，重复运行先删旧块再写新块，不会膨胀

### 中途退出可自愈

下载 1.5G 过程中 `Ctrl+C` 或断网，重新运行脚本会从断点继续，不会损坏已下载内容或留下脏状态。

### 验证

```bash
sdkmanager --version
cmake --version
java -version
ls ~/android-sdk/platforms/
ls ~/android-sdk/ndk/
ls ~/android-sdk/build-tools/
```

## 手动安装

从 [Releases](https://github.com/linkedcpu/termux-android-sdk/releases/tag/android-sdk-termux) 下载：

```bash
pkg install zstd wget
wget https://github.com/linkedcpu/termux-android-sdk/releases/download/android-sdk-termux/android-sdk-termux.tar.zst
wget https://github.com/linkedcpu/termux-android-sdk/releases/download/android-sdk-termux/android-sdk-termux.tar.zst.sha256

# 校验
sha256sum -c android-sdk-termux.tar.zst.sha256

# 解压到 ~/
tar --zstd -xf android-sdk-termux.tar.zst -C ~/
```

然后手动配置环境变量（`~/.bashrc`）：

```bash
export ANDROID_HOME=$HOME/android-sdk
export ANDROID_SDK_ROOT=$ANDROID_HOME
export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$ANDROID_HOME/cmake/3.31.6/bin
export PATH=$PATH:$ANDROID_HOME/ndk/30.0.16248370
```

## 目录结构

```
~/android-sdk/
├── build-tools/
│   ├── 35.0.1/
│   ├── 36.1.0/
│   └── 37.0.0/
├── cmake/
│   ├── 3.22.1/
│   └── 3.31.6/
├── cmdline-tools/
│   └── latest/
│       ├── bin/
│       └── lib/
├── licenses/
├── ndk/
│   ├── 27.0.12077973/
│   ├── 28.0.13004108/
│   ├── 29.0.14206865/
│   └── 30.0.16248370/
├── platform-tools/
└── platforms/
    ├── android-34/
    ├── android-35/
    └── android-36/
```

## 版本切换

### JDK

```bash
jdk17          # 切换到 OpenJDK 17
jdk21          # 切换到 OpenJDK 21（默认）
java -version  # 确认当前版本
```

> JDK 实际路径：`$PREFIX/lib/jvm/java-17-openjdk`、`$PREFIX/lib/jvm/java-21-openjdk`

### NDK

```bash
export PATH=$ANDROID_HOME/ndk/27.0.12077973:$PATH
export PATH=$ANDROID_HOME/ndk/28.0.13004108:$PATH
export PATH=$ANDROID_HOME/ndk/29.0.14206865:$PATH
export PATH=$ANDROID_HOME/ndk/30.0.16248370:$PATH
```

### CMake

```bash
export PATH=$ANDROID_HOME/cmake/3.22.1/bin:$PATH
export PATH=$ANDROID_HOME/cmake/3.31.6/bin:$PATH
```

### Build-tools

```bash
# Gradle 通过 buildToolsVersion 指定；命令行工具可临时切 PATH
export PATH=$ANDROID_HOME/build-tools/37.0.0:$PATH
export PATH=$ANDROID_HOME/build-tools/36.1.0:$PATH
export PATH=$ANDROID_HOME/build-tools/35.0.1:$PATH
```

## Gradle 配置

安装脚本已自动写入 `~/.gradle/gradle.properties`：

```properties
android.aapt2FromMavenOverride=/data/data/com.termux/files/home/android-sdk/build-tools/37.0.0/aapt2
```

这解决了 Termux 下 Gradle 构建时 aapt2 架构不匹配的问题（避免使用 Maven 下载的 x86_64 版本）。build-tools 35.0.1 / 36.1.0 目录主要用于满足 Gradle 对 `buildToolsVersion` 的版本检查，实际执行 aapt2 时统一由 `aapt2FromMavenOverride` 重定向到 37.0.0 的 aarch64 版本。

如需手动配置：

```bash
mkdir -p ~/.gradle
echo "android.aapt2FromMavenOverride=$HOME/android-sdk/build-tools/37.0.0/aapt2" >> ~/.gradle/gradle.properties
```

## 校验

每个 Release 附带 `.sha256` 校验文件：

```bash
sha256sum -c android-sdk-termux.tar.zst.sha256
```

## 重新解压 / 强制重装

脚本通过 `~/android-sdk/.installed_ok` 标记文件判断是否已解压。如需强制重新解压：

```bash
rm -f ~/android-sdk/.installed_ok
bash install.sh
```

如需彻底重装（连同已下载压缩包一起重新下载）：

```bash
rm -f ~/android-sdk-termux.tar.zst ~/android-sdk-termux.tar.zst.sha256
rm -rf ~/android-sdk
bash install.sh
```

## 构建

本仓库通过 GitHub Actions 自动构建，工作流文件：`.github/workflows/packageTermuxAndroidSdk.yml`

触发方式：仓库页面 → **Actions** → **Repack SDK + NDK + CMake** → **Run workflow**

构建流程：

1. 下载 SDK（37.0.0 主包）/ build-tools（35.0.2、36.0.1 来源包）/ NDK（r27-r30）/ CMake（3.22.1、3.31.6）预编译包
2. 从 35.0.2 来源包提取 `build-tools/35.0.1/`、从 36.0.1 来源包提取 `build-tools/36.1.0/`（release tag 与包内目录名不同）
3. `file` 校验三个 build-tools 的 aapt2 均为 aarch64，否则构建失败
4. 用内置 `sdkmanager` 安装 platforms 34/35/36
5. 修复 `cmdline-tools` 目录结构（包裹 `latest/`）
6. 重组为标准 Android SDK 目录结构
7. 用 `zstd -19 -T0` 多线程压缩打包
8. 发布到固定 tag `android-sdk-termux`（每次覆盖更新）

## 压缩格式

采用 **zstd**（Zstandard）压缩：

- 压缩等级：`-19`（高压缩率）
- 多线程：`-T0`（自动用满 CPU 核心）
- 相比 xz：压缩快 5-10 倍，解压快 5-10 倍，体积略大 5-8%

解压需要 zstd：

```bash
pkg install zstd
tar --zstd -xf android-sdk-termux.tar.zst
```

## License

各组件遵循各自的原始 License：

- Android SDK / NDK / Platforms：[Android SDK License](https://developer.android.com/studio/terms)
- CMake：[BSD-3-Clause](https://cmake.org/licensing/)

## 致谢

- [HomuHomu833](https://github.com/HomuHomu833) — 提供 aarch64-linux-android 交叉编译的各组件预编译包
