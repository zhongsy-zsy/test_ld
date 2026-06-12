/*
 * 方法一：-fvisibility=hidden + 显式导出
 * 只导出 public API，内部符号自动隐藏
 */
#include <stdio.h>

#define EXPORT __attribute__((visibility("default")))

static int config_flag = 100;

/* 不导出的内部函数 —— 与 libB 同名也不会冲突 */
void print_msg(void) {
    printf("[libA_hidden] print_msg (internal), config_flag = %d\n", config_flag);
}

/* 导出的公共 API */
EXPORT void libA_public_api(void) {
    printf("[libA_hidden] public API -> ");
    print_msg();
}

EXPORT void libA_show_flag(void) {
    printf("[libA_hidden] config_flag = %d (addr: %p)\n", config_flag, (void *)&config_flag);
}
