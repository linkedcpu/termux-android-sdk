#!/data/data/com.termux/files/usr/bin/bash

# ============================================================
# android-sdk-termux 一键安装脚本
# 仓库: https://github.com/linkedcpu/termux-android-sdk
# 用法: bash install.sh [--proxy <代理URL>]
# 示例: bash install.sh --proxy https://gh-proxy.com
# ============================================================

set -e

# ---------- 颜色 ----------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $1"; }
ok()    { echo -e "${GREEN}[OK]${NC} $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
err()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# ---------- 解析参数 ----------
REPO="linkedcpu/termux-android-sdk"
TAG="android-sdk-termux"
PROXY=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --proxy)
            PROXY="$2"
            shift 2
            ;;
        -h|--help)
            echo "用法: bash install.sh [--proxy <代理URL>]"
            echo
            echo "示例:"
            echo "  bash install.sh                                    # 直连 GitHub"
            echo "  bash install.sh --proxy https://gh-proxy.com        # 使用代理"
            echo "  bash install.sh --proxy https://mirror.ghproxy.com"
            echo
            echo "支持的代理服务:"
            echo "  https://gh-proxy.com"
            echo "  https://mirror.ghproxy.com"
            echo "  https://github.moeyy.xyz"
            echo "  ...（任何支持 https://proxy.com/https://github.com/... 格式的代理）"
            exit 0
            ;;
        *)
            err "未知参数: $1 (使用 -h 查看帮助)"
            ;;
    esac
done

# ---------- 检测 Termux ----------
if [ -z "$PREFIX" ] || [ ! -d "/data/data/com.termux/files" ]; then
    err "请在 Termux 环境中运行此脚本"
fi

# ---------- 配置 ----------
ARCHIVE="android-sdk-termux.tar.zst"
SHA256="android-sdk-termux.tar.zst.sha256"
SDK_DIR="$HOME/android-sdk"
TMP_DIR="$TMPDIR/sdk-install-$$"
mkdir -p "$TMP_DIR"

# 原始 GitHub URL
RAW_URL="https://github.com/$REPO/releases/download/$TAG"
DOWNLOAD_URL="$RAW_URL/$ARCHIVE"
SHA256_URL="$RAW_URL/$SHA256"

# 如果指定了代理，包装 URL
if [ -n "$PROXY" ]; then
    # 去掉末尾斜杠
    PROXY="${PROXY%/}"
    DOWNLOAD_URL="$PROXY/$DOWNLOAD_URL"
    SHA256_URL="$PROXY/$SHA256_URL"
    info "使用代理: $PROXY"
else
    info "直连 GitHub（无代理）"
fi

info "安装目录: $SDK_DIR"

# ---------- 安装依赖 ----------
info "检查并安装依赖..."
pkg update -y -q
pkg install -y -q zstd wget openjdk-17 openjdk-21 2>/dev/null || true

# ---------- 下载 ----------
cd "$TMP_DIR"

info "下载 Release 包..."
info "URL: $DOWNLOAD_URL"
wget -q --show-progress "$DOWNLOAD_URL" -O "$ARCHIVE"

# 下载校验文件（可选）
wget -q "$SHA256_URL" -O "$SHA256" 2>/dev/null || true

# ---------- 校验 ----------
if [ -f "$SHA256" ]; then
    info "校验 SHA256..."
    sed -i "s|.*android-sdk-termux|$ARCHIVE|" "$SHA256" 2>/dev/null || true
    cd "$TMP_DIR"
    if sha256sum -c "$SHA256" 2>/dev/null; then
        ok "SHA256 校验通过"
    else
        warn "SHA256 校验失败（可能文件名不匹配），继续安装..."
    fi
else
    warn "未找到校验文件，跳过校验"
fi

# ---------- 解压 ----------
info "解压到 $SDK_DIR ..."
rm -rf "$SDK_DIR"
tar --zstd -xf "$ARCHIVE" -C "$HOME/"
ok "解压完成"

# ---------- 环境变量 (SDK) ----------
info "配置环境变量..."
BASHRC="$HOME/.bashrc"
ZSHRC="$HOME/.zshrc"

ENV_LINES="
# >>> android-sdk-termux >>>
export ANDROID_HOME=$SDK_DIR
export ANDROID_SDK_ROOT=\$ANDROID_HOME
export PATH=\$PATH:\$ANDROID_HOME/cmdline-tools/latest/bin
export PATH=\$PATH:\$ANDROID_HOME/platform-tools
export PATH=\$PATH:\$ANDROID_HOME/cmake/3.31.6/bin
export PATH=\$PATH:\$ANDROID_HOME/ndk/30.0.16248370
# <<< android-sdk-termux <<<
"

for rc in "$BASHRC" "$ZSHRC"; do
    if [ -f "$rc" ]; then
        sed -i '/# >>> android-sdk-termux/,/# <<< android-sdk-termux/d' "$rc" 2>/dev/null || true
        echo "$ENV_LINES" >> "$rc"
    fi
done

# 当前 shell 生效
export ANDROID_HOME="$SDK_DIR"
export ANDROID_SDK_ROOT="$SDK_DIR"
export PATH="$PATH:$SDK_DIR/cmdline-tools/latest/bin"
export PATH="$PATH:$SDK_DIR/platform-tools"
export PATH="$PATH:$SDK_DIR/cmake/3.31.6/bin"
export PATH="$PATH:$SDK_DIR/ndk/30.0.16248370"

# ---------- Java 切换 ----------
info "配置 Java 版本切换..."
JAVA_SWITCHER="
# >>> java switcher >>>
jdk17() { export JAVA_HOME=\$PREFIX/lib/jvm/java-17-openjdk; export PATH=\$JAVA_HOME/bin:\$PATH; java -version; }
jdk21() { export JAVA_HOME=\$PREFIX/lib/jvm/java-21-openjdk; export PATH=\$JAVA_HOME/bin:\$PATH; java -version; }
# 默认使用 JDK 21
jdk21 > /dev/null 2>&1 || true
# <<< java switcher <<<
"

for rc in "$BASHRC" "$ZSHRC"; do
    if [ -f "$rc" ]; then
        sed -i '/# >>> java switcher/,/# <<< java switcher/d' "$rc" 2>/dev/null || true
        echo "$JAVA_SWITCHER" >> "$rc"
    fi
done

export JAVA_HOME="$PREFIX/lib/jvm/java-21-openjdk"
export PATH="$JAVA_HOME/bin:$PATH"

# ---------- Gradle aapt2 配置 ----------
info "配置 gradle.properties (aapt2FromMavenOverride)..."
GRADLE_DIR="$HOME/.gradle"
GRADLE_PROP="$GRADLE_DIR/gradle.properties"
mkdir -p "$GRADLE_DIR"
touch "$GRADLE_PROP"

AAPT2_PATH="$SDK_DIR/build-tools/37.0.0/aapt2"
AAPT2_CONF="android.aapt2FromMavenOverride=$AAPT2_PATH"

sed -i '/^android\.aapt2FromMavenOverride=.*/d' "$GRADLE_PROP" 2>/dev/null || true
echo "$AAPT2_CONF" >> "$GRADLE_PROP"
ok "已写入: $GRADLE_PROP"

# ---------- 验证 ----------
echo
info "验证安装..."
echo -n "  sdkmanager: " && (sdkmanager --version 2>/dev/null || echo "未找到（可能需要 source ~/.bashrc）")
echo -n "  cmake:      " && (cmake --version 2>/dev/null | head -1 || echo "未找到")
echo -n "  java:       " && (java -version 2>&1 | head -1 || echo "未找到")
echo -n "  platforms:  " && ls "$SDK_DIR/platforms/" 2>/dev/null || echo "未找到"
echo -n "  NDK:        " && ls "$SDK_DIR/ndk/" 2>/dev/null || echo "未找到"
echo -n "  aapt2:      " && ls "$AAPT2_PATH" 2>/dev/null || echo "未找到"

# ---------- 清理 ----------
rm -rf "$TMP_DIR"

echo
ok "安装完成！"
echo
echo -e "${CYAN}下一步：${NC}"
echo "  source ~/.bashrc              # 让环境变量在当前 shell 生效"
echo "  sdkmanager --list             # 查看已安装的 SDK 组件"
echo
echo -e "${CYAN}切换 JDK 版本：${NC}"
echo "  jdk17                         # 切换到 OpenJDK 17"
echo "  jdk21                         # 切换到 OpenJDK 21（默认）"
echo
echo -e "${CYAN}切换 NDK 版本：${NC}"
echo "  export PATH=\$ANDROID_HOME/ndk/27.0.12077973:\$PATH"
echo "  export PATH=\$ANDROID_HOME/ndk/28.0.13004108:\$PATH"
echo "  export PATH=\$ANDROID_HOME/ndk/29.0.14206865:\$PATH"
echo "  export PATH=\$ANDROID_HOME/ndk/30.0.16248370:\$PATH"
echo
echo -e "${CYAN}切换 CMake 版本：${NC}"
echo "  export PATH=\$ANDROID_HOME/cmake/3.22.1/bin:\$PATH"
echo "  export PATH=\$ANDROID_HOME/cmake/3.31.6/bin:\$PATH"
echo
echo -e "${CYAN}Gradle 配置：${NC}"
echo "  已自动写入 $GRADLE_PROP"
echo "  android.aapt2FromMavenOverride=$AAPT2_PATH"
