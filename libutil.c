/*
 * 一个普通工具库，导出 my_log 函数
 * 用于演示 LD_PRELOAD 拦截自定义函数（避免 Android 对 malloc 的特殊处理）
 */
#include <stdio.h>

void my_log(const char *msg) {
    printf("[libutil 原始] my_log: %s\n", msg);
}

int my_add(int a, int b) {
    printf("[libutil 原始] my_add(%d, %d) = %d\n", a, b, a + b);
    return a + b;
}
