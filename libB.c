#include <stdio.h>

int config_flag = 200;

void print_msg(void) {
    printf("[libB] print_msg called, config_flag = %d\n", config_flag);
}

void libB_set_flag(int val) {
    config_flag = val;
    printf("[libB] set config_flag = %d\n", config_flag);
}

void libB_show_flag(void) {
    printf("[libB] config_flag = %d (addr: %p)\n", config_flag, (void *)&config_flag);
}
