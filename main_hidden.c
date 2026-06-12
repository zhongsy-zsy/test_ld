/*
 * 方法一验证：-fvisibility=hidden 隔离效果
 * 两个库各自有 print_msg，但因为 hidden 所以互不干扰
 */
#include <stdio.h>

extern void libA_public_api(void);
extern void libA_show_flag(void);
extern void libB_public_api(void);
extern void libB_show_flag(void);

int main(void) {
    printf("===== -fvisibility=hidden 隔离演示 =====\n\n");

    printf("[1] 调用各自的 public API (内部 print_msg 互不干扰):\n");
    libA_public_api();
    libB_public_api();

    printf("\n[2] config_flag 地址对比 (应该各自独立):\n");
    libA_show_flag();
    libB_show_flag();

    printf("\n===== 结束 =====\n");
    return 0;
}
