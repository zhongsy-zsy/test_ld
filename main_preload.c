/*
 * LD_PRELOAD 演示
 * 正常调用 libutil 的函数，通过 LD_PRELOAD 注入 hook_util.so 观察行为变化
 */
#include <stdio.h>

extern void my_log(const char *msg);
extern int my_add(int a, int b);

int main(void) {
    printf("===== LD_PRELOAD 演示 =====\n\n");

    printf("[1] 调用 my_log:\n");
    my_log("hello from main");
    my_log("second call");
    my_log("third call");

    printf("\n[2] 调用 my_add:\n");
    int result = my_add(3, 4);
    printf("    main 收到的返回值: %d (正确应为 7)\n", result);

    printf("\n===== 结束 =====\n");
    return 0;
}
