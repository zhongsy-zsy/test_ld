#include <stdio.h>

/* libB 内部函数调用 print_msg，用来演示即使 libB 自己内部调用
   print_msg，也可能被重定向到 libA 的版本 */
void print_msg(void);

void libB_call_print_msg(void) {
    printf("[libB] libB_call_print_msg -> calling print_msg():\n");
    printf("       ");
    print_msg();
}
