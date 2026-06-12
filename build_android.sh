#!/bin/bash
set -e

# ---- 配置 ----
NDK_HOME="${ANDROID_NDK_HOME:-$HOME/Library/Android/sdk/ndk}"
# 自动选最新版本的 NDK
NDK_VERSION=$(ls "$NDK_HOME" | sort -V | tail -1)
NDK="$NDK_HOME/$NDK_VERSION"

ARCH="${1:-arm64}"  # 支持 arm64 / arm / x86_64

case "$ARCH" in
    arm64)
        TARGET=aarch64-linux-android
        ABI=arm64-v8a
        ;;
    arm)
        TARGET=armv7a-linux-androideabi
        ABI=armeabi-v7a
        ;;
    x86_64)
        TARGET=x86_64-linux-android
        ABI=x86_64
        ;;
    *)
        echo "用法: $0 [arm64|arm|x86_64]"
        exit 1
        ;;
esac

API=28  # Android 9.0+
TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/darwin-x86_64"
CC="$TOOLCHAIN/bin/${TARGET}${API}-clang"
OUT="build_android/$ABI"

echo "========================================"
echo " NDK: $NDK_VERSION"
echo " 架构: $ARCH ($ABI)"
echo " 编译器: $CC"
echo " 输出目录: $OUT"
echo "========================================"

if [ ! -f "$CC" ]; then
    echo "错误: 找不到编译器 $CC"
    echo "请检查 NDK 版本和路径"
    exit 1
fi

mkdir -p "$OUT"

CFLAGS="-Wall -Wextra -g -O0"
SO_FLAGS="-shared -fPIC"

echo ""
echo "[1/5] 编译 libA.so (默认 visibility)"
$CC $CFLAGS $SO_FLAGS -o "$OUT/libA.so" libA.c
echo "  -> $OUT/libA.so"

echo "[2/5] 编译 libB.so (默认 visibility)"
$CC $CFLAGS $SO_FLAGS -o "$OUT/libB.so" libB.c libB_internal.c
echo "  -> $OUT/libB.so"

echo "[3/5] 编译 libA_hidden.so / libB_hidden.so (visibility=hidden)"
$CC $CFLAGS $SO_FLAGS -fvisibility=hidden -o "$OUT/libA_hidden.so" libA_hidden.c
$CC $CFLAGS $SO_FLAGS -fvisibility=hidden -o "$OUT/libB_hidden.so" libB_hidden.c
echo "  -> $OUT/libA_hidden.so, libB_hidden.so"

echo "[4/6] 编译 libutil.so + hook_util.so (LD_PRELOAD 用)"
$CC $CFLAGS $SO_FLAGS -o "$OUT/libutil.so" libutil.c
$CC $CFLAGS $SO_FLAGS -o "$OUT/hook_util.so" hook_util.c -ldl
$CC $CFLAGS $SO_FLAGS -o "$OUT/hook_malloc.so" hook_malloc.c -ldl
echo "  -> $OUT/libutil.so, hook_util.so, hook_malloc.so"

echo "[5/6] 编译可执行文件"

# main_collision: 运行时 dlopen 决定加载顺序
$CC $CFLAGS -o "$OUT/main_collision" main_collision.c -ldl
echo "  -> main_collision (运行时: ./main_collision AB 或 BA)"

# main_dlopen
$CC $CFLAGS -o "$OUT/main_dlopen" main_dlopen.c -ldl
echo "  -> main_dlopen"

# main_hidden
$CC $CFLAGS -o "$OUT/main_hidden" main_hidden.c \
    -L"$OUT" -lA_hidden -lB_hidden -Wl,-rpath,'$ORIGIN'
echo "  -> main_hidden"

# main_preload: 链接 libutil.so
$CC $CFLAGS -o "$OUT/main_preload" main_preload.c \
    -L"$OUT" -lutil -Wl,-rpath,'$ORIGIN'
echo "  -> main_preload (LD_PRELOAD=./hook_util.so ./main_preload)"

echo ""
echo "========================================"
echo " 编译完成！文件列表:"
echo "========================================"
ls -la "$OUT"

echo ""
echo "下一步: 运行 ./run_android.sh 推送到手机执行"
