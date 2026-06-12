/*
 * 场景三：LD_PRELOAD 拦截 malloc
 * 统计 malloc 调用次数，然后转发到真正的 malloc
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <dlfcn.h>

static int malloc_count = 0;

void *malloc(size_t size) {
    static void *(*real_malloc)(size_t) = NULL;
    if (!real_malloc) {
        real_malloc = (void *(*)(size_t))dlsym(RTLD_NEXT, "malloc");
    }

    malloc_count++;
    /* 不能在这里用 printf，因为 printf 内部也会调用 malloc，会递归 */
    return real_malloc(size);
}

__attribute__((destructor))
void report(void) {
    fprintf(stderr, "\n[hook_malloc] 程序退出，共拦截 malloc 调用 %d 次\n", malloc_count);
}
