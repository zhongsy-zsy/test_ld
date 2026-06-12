#!/bin/bash
set -e

ARCH="${1:-arm64}"

case "$ARCH" in
    arm64)  ABI=arm64-v8a ;;
    arm)    ABI=armeabi-v7a ;;
    x86_64) ABI=x86_64 ;;
    *)      echo "用法: $0 [arm64|arm|x86_64]"; exit 1 ;;
esac

OUT="build_android/$ABI"
REMOTE_DIR="/data/local/tmp/test_ld"

if [ ! -d "$OUT" ]; then
    echo "错误: 先运行 ./build_android.sh $ARCH 编译"
    exit 1
fi

echo "========================================"
echo " 推送文件到 Android 设备 ($ABI)"
echo " 设备目录: $REMOTE_DIR"
echo "========================================"

adb shell "mkdir -p $REMOTE_DIR"
adb push "$OUT"/* "$REMOTE_DIR/"
adb shell "chmod 755 $REMOTE_DIR/*"

echo ""
echo "=========================================="
echo " 测试 1: 符号冲突 — 运行时先加载 A"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_LIBRARY_PATH=. ./main_collision AB"

echo ""
echo "=========================================="
echo " 测试 2: 符号冲突 — 运行时先加载 B"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_LIBRARY_PATH=. ./main_collision BA"

echo ""
echo "=========================================="
echo " 测试 3: RTLD_LOCAL 隔离"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_LIBRARY_PATH=. ./main_dlopen"

echo ""
echo "=========================================="
echo " 测试 4: -fvisibility=hidden 隔离"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_LIBRARY_PATH=. ./main_hidden"

echo ""
echo "=========================================="
echo " 测试 5a: 不使用 LD_PRELOAD (正常调用 libutil)"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_LIBRARY_PATH=. ./main_preload"

echo ""
echo "=========================================="
echo " 测试 5b: 使用 LD_PRELOAD 拦截自定义函数"
echo "=========================================="
adb shell "cd $REMOTE_DIR && LD_PRELOAD=$REMOTE_DIR/hook_util.so LD_LIBRARY_PATH=. ./main_preload" 2>&1 || \
    echo "(注意: Android 高版本可能限制 LD_PRELOAD，需要 root)"

echo ""
echo "=========================================="
echo " 测试 6: 符号对比 (NDK readelf)"
echo "=========================================="
READELF="$ANDROID_NDK_HOME/$(ls "$ANDROID_NDK_HOME" | sort -V | tail -1)/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-readelf"
if [ -f "$READELF" ]; then
    echo "--- libA.so (默认 visibility) GLOBAL 符号:"
    $READELF -sW "$OUT/libA.so" | grep -E 'GLOBAL.*(FUNC|OBJECT)' | grep -v UND
    echo ""
    echo "--- libA_hidden.so (visibility=hidden) GLOBAL 符号:"
    $READELF -sW "$OUT/libA_hidden.so" | grep -E 'GLOBAL.*(FUNC|OBJECT)' | grep -v UND
else
    echo "(llvm-readelf 不可用)"
fi

echo ""
echo "=========================================="
echo " 全部测试完成"
echo "=========================================="
echo ""
echo "手动执行: adb shell"
echo "  cd $REMOTE_DIR"
echo "  LD_LIBRARY_PATH=. ./main_collision AB"
echo "  LD_LIBRARY_PATH=. ./main_collision BA"
echo "  LD_LIBRARY_PATH=. ./main_preload                                     # 正常"
echo "  LD_PRELOAD=$REMOTE_DIR/hook_util.so LD_LIBRARY_PATH=. ./main_preload  # 拦截"
