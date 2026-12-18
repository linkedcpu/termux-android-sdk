#!/data/data/com.termux/files/usr/bin/bash

# ============================================================
# android-sdk-termux 一键安装脚本
# 仓库: https://github.com/linkedcpu/termux-android-sdk
# 用法: bash install.sh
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

# ---------- 内置代理 ----------
PROXY="https://gh-proxy.com"
# PROXY=""  # 直连（取消注释即可）

# ---------- 检测 Termux ----------
if [ -z "$PREFIX" ] || [ ! -d "/data/data/com.termux/files" ]; then
    err "请在 Termux 环境中运行此脚本"
fi

# ---------- 配置 ----------
REPO="linkedcpu/termux-android-sdk"
TAG="android-sdk-termux"
ARCHIVE="android-sdk-termux.tar.zst"
SHA256="android-sdk-termux.tar.zst.sha256"
SDK_DIR="$HOME/android-sdk"
DOWNLOAD_DIR="$HOME"
FLAG_FILE="$SDK_DIR/.installed_ok"

RAW_URL="https://github.com/$REPO/releases/download/$TAG"
DOWNLOAD_URL="$RAW_URL/$ARCHIVE"
SHA256_URL="$RAW_URL/$SHA256"

if [ -n "$PROXY" ]; then
    PROXY="${PROXY%/}"
    DOWNLOAD_URL="$PROXY/$DOWNLOAD_URL"
    SHA256_URL="$PROXY/$SHA256_URL"
    info "使用代理: $PROXY"
else
    info "直连 GitHub"
fi

info "安装目录: $SDK_DIR"
info "下载目录: $DOWNLOAD_DIR"

# ---------- 安装依赖 ----------
info "检查并安装依赖..."
pkg update -y -q
pkg install -y -q zstd wget openjdk-17 openjdk-21 2>/dev/null || true

# ---------- 本地校验 & 按需下载 ----------
NEED_DOWNLOAD=1

if [ -f "$DOWNLOAD_DIR/$ARCHIVE" ] && [ -f "$DOWNLOAD_DIR/$SHA256" ]; then
    info "本地已存在压缩包和校验文件，正在校验..."
    EXPECTED=$(awk '{print $1}' "$DOWNLOAD_DIR/$SHA256" | head -1)
    ACTUAL=$(sha256sum "$DOWNLOAD_DIR/$ARCHIVE" | awk '{print $1}')
    if [ "$EXPECTED" = "$ACTUAL" ]; then
        ok "本地文件校验通过"
        NEED_DOWNLOAD=0
    else
        warn "本地文件校验不匹配"
        warn "  期望: $EXPECTED"
        warn "  实际: $ACTUAL"
        warn "将重新下载..."
    fi
else
    info "本地文件不完整，需要下载"
fi

if [ "$NEED_DOWNLOAD" -eq 1 ]; then
    info "下载 Release 包..."
    info "URL: $DOWNLOAD_URL"
    # 不用 -O，让 wget -c 正确续传（URL 末段即文件名）
    cd "$DOWNLOAD_DIR"
    if ! wget -q --show-progress -c "$DOWNLOAD_URL"; then
        err "下载失败！请检查网络连接或代理是否可用"
    fi

    info "下载校验文件..."
    if ! wget -q "$SHA256_URL" -O "$DOWNLOAD_DIR/$SHA256"; then
        warn "校验文件下载失败，跳过校验"
    else
        EXPECTED=$(awk '{print $1}' "$DOWNLOAD_DIR/$SHA256" | head -1)
        ACTUAL=$(sha256sum "$DOWNLOAD_DIR/$ARCHIVE" | awk '{print $1}')
        if [ "$EXPECTED" = "$ACTUAL" ]; then
            ok "SHA256 校验通过"
        else
            warn "SHA256 校验失败（期望: $EXPECTED，实际: $ACTUAL）"
            warn "继续安装..."
        fi
    fi
fi

# ---------- 按需解压（flag 文件判断） ----------
if [ -f "$FLAG_FILE" ]; then
    ok "检测到 $FLAG_FILE，SDK 已解压完成，跳过解压"
else
    info "解压到 $SDK_DIR ..."
    rm -rf "$SDK_DIR"
    tar --zstd -xf "$DOWNLOAD_DIR/$ARCHIVE" -C "$HOME/"
    # 写入 flag 文件（单行原子写入，避免中途退出导致状态不一致）
    ACTUAL_HASH=$(sha256sum "$DOWNLOAD_DIR/$ARCHIVE" | awk '{print $1}')
    echo "installed_at=$(date -Iseconds) archive_hash=$ACTUAL_HASH archive=$ARCHIVE" > "$FLAG_FILE"
    ok "解压完成"
fi

# ---------- 环境变量 (SDK) ----------
info "配置环境变量..."
BASHRC="$HOME/.bashrc"
ZSHRC="$HOME/.zshrc"

# ★ 修复：全新 Termux 没有 .bashrc/.zshrc，先 touch 确保文件存在
touch "$BASHRC" "$ZSHRC" 2>/dev/null || true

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
    # 只有标记完整时才做范围删除，防止吞掉 rc 文件其他内容
    if grep -q '# >>> android-sdk-termux >>>' "$rc" && grep -q '# <<< android-sdk-termux <<<' "$rc"; then
        sed -i '/# >>> android-sdk-termux/,/# <<< android-sdk-termux/d' "$rc"
    elif grep -q '# >>> android-sdk-termux' "$rc"; then
        # 标记不完整（被手动改过），只删包含标记的行
        sed -i '/# >>> android-sdk-termux/d' "$rc"
        sed -i '/# <<< android-sdk-termux/d' "$rc"
    fi
    echo "$ENV_LINES" >> "$rc"
done

# 验证写入
for rc in "$BASHRC" "$ZSHRC"; do
    if grep -q "ANDROID_HOME" "$rc" 2>/dev/null; then
        ok "$rc 环境变量写入成功"
    else
        warn "$rc 环境变量写入可能失败，请手动检查"
    fi
done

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
    if grep -q '# >>> java switcher >>>' "$rc" && grep -q '# <<< java switcher <<<' "$rc"; then
        sed -i '/# >>> java switcher/,/# <<< java switcher/d' "$rc"
    elif grep -q '# >>> java switcher' "$rc"; then
        sed -i '/# >>> java switcher/d' "$rc"
        sed -i '/# <<< java switcher/d' "$rc"
    fi
    echo "$JAVA_SWITCHER" >> "$rc"
done

# 验证 Java switcher 写入
for rc in "$BASHRC" "$ZSHRC"; do
    if grep -q "jdk21" "$rc" 2>/dev/null; then
        ok "$rc Java switcher 写入成功"
    else
        warn "$rc Java switcher 写入可能失败"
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
echo -n "  platforms:  " && (ls "$SDK_DIR/platforms/" 2>/dev/null || echo "未找到")
echo -n "  NDK:        " && (ls "$SDK_DIR/ndk/" 2>/dev/null || echo "未找到")
echo -n "  aapt2:      " && (ls "$AAPT2_PATH" 2>/dev/null || echo "未找到")

# ---------- 完成 ----------
echo
ok "安装完成！压缩包保留于 $DOWNLOAD_DIR/$ARCHIVE"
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
echo
echo -e "${CYAN}强制重装：${NC}"
echo "  rm -f $FLAG_FILE && bash install.sh"
