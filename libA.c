#include <stdio.h>

int config_flag = 100;

void print_msg(void) {
    printf("[libA] print_msg called, config_flag = %d\n", config_flag);
}

void libA_set_flag(int val) {
    config_flag = val;
    printf("[libA] set config_flag = %d\n", config_flag);
}

void libA_show_flag(void) {
    printf("[libA] config_flag = %d (addr: %p)\n", config_flag, (void *)&config_flag);
}
