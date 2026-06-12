#include <stdio.h>

#define EXPORT __attribute__((visibility("default")))

static int config_flag = 200;

void print_msg(void) {
    printf("[libB_hidden] print_msg (internal), config_flag = %d\n", config_flag);
}

EXPORT void libB_public_api(void) {
    printf("[libB_hidden] public API -> ");
    print_msg();
}

EXPORT void libB_show_flag(void) {
    printf("[libB_hidden] config_flag = %d (addr: %p)\n", config_flag, (void *)&config_flag);
}
