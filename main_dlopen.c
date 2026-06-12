/*
 * 场景四：使用 dlopen + RTLD_LOCAL 隔离符号
 */
#include <stdio.h>
#include <dlfcn.h>

#ifdef __APPLE__
#define LIB_A "./libA.dylib"
#define LIB_B "./libB.dylib"
#else
#define LIB_A "./libA.so"
#define LIB_B "./libB.so"
#endif

typedef void (*print_msg_fn)(void);
typedef void (*set_flag_fn)(int);
typedef void (*show_flag_fn)(void);

int main(void) {
    printf("===== RTLD_LOCAL 隔离演示 =====\n\n");

    /* ---- RTLD_GLOBAL：符号进入全局表，会冲突 ---- */
    printf("[1] 使用 RTLD_GLOBAL 加载 (会冲突):\n");
    void *hA_g = dlopen(LIB_A, RTLD_LAZY | RTLD_GLOBAL);
    void *hB_g = dlopen(LIB_B, RTLD_LAZY | RTLD_GLOBAL);
    if (!hA_g || !hB_g) {
        printf("    dlopen failed: %s\n", dlerror());
        return 1;
    }

    print_msg_fn pmA_g = (print_msg_fn)dlsym(hA_g, "print_msg");
    print_msg_fn pmB_g = (print_msg_fn)dlsym(hB_g, "print_msg");
    printf("    dlsym(libA, print_msg) -> %p\n", (void *)pmA_g);
    printf("    dlsym(libB, print_msg) -> %p\n", (void *)pmB_g);
    printf("    调用 dlsym(libA): ");
    pmA_g();
    printf("    调用 dlsym(libB): ");
    pmB_g();

    dlclose(hA_g);
    dlclose(hB_g);

    /* ---- RTLD_LOCAL：符号隔离，不冲突 ---- */
    printf("\n[2] 使用 RTLD_LOCAL 加载 (隔离):\n");
    void *hA_l = dlopen(LIB_A, RTLD_LAZY | RTLD_LOCAL);
    void *hB_l = dlopen(LIB_B, RTLD_LAZY | RTLD_LOCAL);
    if (!hA_l || !hB_l) {
        printf("    dlopen failed: %s\n", dlerror());
        return 1;
    }

    print_msg_fn pmA_l = (print_msg_fn)dlsym(hA_l, "print_msg");
    print_msg_fn pmB_l = (print_msg_fn)dlsym(hB_l, "print_msg");
    printf("    dlsym(libA, print_msg) -> %p\n", (void *)pmA_l);
    printf("    dlsym(libB, print_msg) -> %p\n", (void *)pmB_l);
    printf("    调用 dlsym(libA): ");
    pmA_l();
    printf("    调用 dlsym(libB): ");
    pmB_l();

    /* 验证 config_flag 也被隔离 */
    printf("\n[3] RTLD_LOCAL 下全局变量隔离验证:\n");
    set_flag_fn setA = (set_flag_fn)dlsym(hA_l, "libA_set_flag");
    show_flag_fn showA = (show_flag_fn)dlsym(hA_l, "libA_show_flag");
    show_flag_fn showB = (show_flag_fn)dlsym(hB_l, "libB_show_flag");
    printf("    修改前:\n    ");
    showA();
    printf("    ");
    showB();
    setA(999);
    printf("    修改 libA config_flag=999 后:\n    ");
    showA();
    printf("    ");
    showB();

    dlclose(hA_l);
    dlclose(hB_l);

    printf("\n===== 结束 =====\n");
    return 0;
}
