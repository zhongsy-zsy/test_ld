/*
 * LD_PRELOAD 拦截库 —— 劫持 libutil 中的 my_log 和 my_add
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <dlfcn.h>

static int call_count = 0;

void my_log(const char *msg) {
    call_count++;
    /* 调用原始实现 */
    void (*real_my_log)(const char *) = (void (*)(const char *))dlsym(RTLD_NEXT, "my_log");
    printf("[hook 拦截] >>>>  my_log 被劫持! 第 %d 次调用  <<<<\n", call_count);
    if (real_my_log)
        real_my_log(msg);
    else
        printf("[hook 拦截] 原始 my_log 未找到, msg: %s\n", msg);
}

int my_add(int a, int b) {
    int (*real_my_add)(int, int) = (int (*)(int, int))dlsym(RTLD_NEXT, "my_add");
    printf("[hook 拦截] >>>>  my_add 被劫持! 篡改结果为 a*b  <<<<\n");
    if (real_my_add) {
        real_my_add(a, b);
    }
    return a * b;  /* 故意返回错误结果 */
}

__attribute__((destructor))
void report(void) {
    fprintf(stderr, "\n[hook_util] 程序退出，共拦截 my_log 调用 %d 次\n", call_count);
}
