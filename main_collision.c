/*
 * 符号冲突演示 —— 运行时决定加载顺序
 * 用法: ./main_collision [AB|BA]
 *   AB = 先加载 libA 再加载 libB (默认)
 *   BA = 先加载 libB 再加载 libA
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>

#ifdef __APPLE__
#define LIB_A "./libA.dylib"
#define LIB_B "./libB.dylib"
#else
#define LIB_A "./libA.so"
#define LIB_B "./libB.so"
#endif

typedef void (*void_fn)(void);
typedef void (*set_flag_fn)(int);

static void *load_or_die(const char *path) {
    void *h = dlopen(path, RTLD_LAZY | RTLD_GLOBAL);
    if (!h) {
        fprintf(stderr, "dlopen(%s) failed: %s\n", path, dlerror());
        exit(1);
    }
    printf("    已加载: %s\n", path);
    return h;
}

static void *sym_or_die(void *h, const char *name) {
    void *s = dlsym(h, name);
    if (!s) {
        fprintf(stderr, "dlsym(%s) failed: %s\n", name, dlerror());
        exit(1);
    }
    return s;
}

int main(int argc, char *argv[]) {
    int a_first = 1;
    if (argc > 1 && strcmp(argv[1], "BA") == 0)
        a_first = 0;

    const char *first_lib  = a_first ? LIB_A : LIB_B;
    const char *second_lib = a_first ? LIB_B : LIB_A;

    printf("===== 符号冲突演示 (运行时加载) =====\n");
    printf("加载顺序: %s -> %s\n\n", first_lib, second_lib);

    /* RTLD_GLOBAL: 符号进入全局表，先加载的同名符号胜出 */
    void *h_first  = load_or_die(first_lib);
    void *h_second = load_or_die(second_lib);

    /* 通过 RTLD_DEFAULT 查找 print_msg —— 模拟普通链接时的符号解析 */
    void_fn print_msg = (void_fn)dlsym(RTLD_DEFAULT, "print_msg");

    /* 分别拿各自独有的函数 */
    set_flag_fn  libA_set_flag  = (set_flag_fn)sym_or_die(a_first ? h_first : h_second, "libA_set_flag");
    void_fn      libA_show_flag = (void_fn)sym_or_die(a_first ? h_first : h_second, "libA_show_flag");
    void_fn      libB_show_flag = (void_fn)sym_or_die(a_first ? h_second : h_first, "libB_show_flag");
    void_fn      libB_call_print_msg = (void_fn)sym_or_die(a_first ? h_second : h_first, "libB_call_print_msg");

    /* 1. 调用全局 print_msg */
    printf("\n[1] 通过 RTLD_DEFAULT 查找 print_msg() —— 先加载的库胜出:\n    ");
    print_msg();

    /* 2. config_flag 地址对比 */
    printf("\n[2] 全局变量 config_flag 地址对比:\n");
    libA_show_flag();
    libB_show_flag();

    /* 3. 通过 libA 修改 config_flag，观察 libB 是否被影响 */
    printf("\n[3] 通过 libA 设置 config_flag = 999:\n");
    libA_set_flag(999);
    printf("    libA 看到的值: ");
    libA_show_flag();
    printf("    libB 看到的值: ");
    libB_show_flag();

    /* 4. libB 内部调用 print_msg，观察是否被劫持 */
    printf("\n[4] libB 内部调用 print_msg (可能被劫持到先加载库的版本):\n");
    libB_call_print_msg();

    printf("\n===== 结束 =====\n");

    dlclose(h_first);
    dlclose(h_second);
    return 0;
}
