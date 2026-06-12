CC = gcc
CFLAGS = -Wall -Wextra -g
LDFLAGS_SO = -shared -fPIC

# macOS 与 Linux 的差异
UNAME := $(shell uname)
ifeq ($(UNAME), Darwin)
    SO_EXT = .dylib
    # macOS 使用 -flat_namespace 让符号行为更接近 Linux ELF 默认行为
    FLAT_NS = -Wl,-flat_namespace
    PRELOAD_ENV = DYLD_INSERT_LIBRARIES
    PRELOAD_FORCE = DYLD_FORCE_FLAT_NAMESPACE=1
    # macOS 需要 ad-hoc 签名
    SIGN = codesign -s - -f
else
    SO_EXT = .so
    FLAT_NS =
    PRELOAD_ENV = LD_PRELOAD
    PRELOAD_FORCE =
    SIGN = @true
endif

ALL_LIBS = libA$(SO_EXT) libB$(SO_EXT) libA_hidden$(SO_EXT) libB_hidden$(SO_EXT) hook_malloc$(SO_EXT)
ALL_BINS = main_collision main_preload main_dlopen main_hidden

.PHONY: all clean sign run_collision run_collision_reverse run_preload run_dlopen run_hidden run_all

all: $(ALL_LIBS) $(ALL_BINS) sign

# macOS ad-hoc 签名
sign: $(ALL_LIBS) $(ALL_BINS)
	@for f in $(ALL_LIBS) $(ALL_BINS); do $(SIGN) $$f 2>/dev/null; done

# ---- 共享库 ----
libA$(SO_EXT): libA.c
	$(CC) $(CFLAGS) $(LDFLAGS_SO) $(FLAT_NS) -o $@ $<

libB$(SO_EXT): libB.c libB_internal.c
	$(CC) $(CFLAGS) $(LDFLAGS_SO) $(FLAT_NS) -o $@ $^

libA_hidden$(SO_EXT): libA_hidden.c
	$(CC) $(CFLAGS) $(LDFLAGS_SO) -fvisibility=hidden -o $@ $<

libB_hidden$(SO_EXT): libB_hidden.c
	$(CC) $(CFLAGS) $(LDFLAGS_SO) -fvisibility=hidden -o $@ $<

hook_malloc$(SO_EXT): hook_malloc.c
	$(CC) $(CFLAGS) $(LDFLAGS_SO) -o $@ $< -ldl

# ---- 可执行文件 ----
main_collision: main_collision.c libA$(SO_EXT) libB$(SO_EXT)
	$(CC) $(CFLAGS) -o $@ $< -L. -lA -lB -Wl,-rpath,'$$ORIGIN'

main_preload: main_preload.c
	$(CC) $(CFLAGS) -o $@ $<

main_dlopen: main_dlopen.c
	$(CC) $(CFLAGS) -o $@ $< -ldl -Wl,-rpath,'$$ORIGIN'

main_hidden: main_hidden.c libA_hidden$(SO_EXT) libB_hidden$(SO_EXT)
	$(CC) $(CFLAGS) -o $@ $< -L. -lA_hidden -lB_hidden -Wl,-rpath,'$$ORIGIN'

# ---- 运行演示 ----
run_collision: all
	@echo ""
	@echo "=========================================="
	@echo " 测试 1: 链接顺序 -lA -lB (A 先加载)"
	@echo "=========================================="
	./main_collision
	@echo ""
	@echo "--- libA 导出的符号:"
	@nm -g libA$(SO_EXT) | grep " T "
	@echo "--- libB 导出的符号:"
	@nm -g libB$(SO_EXT) | grep " T "

run_collision_reverse: all
	@echo ""
	@echo "=========================================="
	@echo " 测试 2: 链接顺序 -lB -lA (B 先加载)"
	@echo "=========================================="
	$(CC) $(CFLAGS) -o main_collision_rev main_collision.c -L. -lB -lA -Wl,-rpath,'$$ORIGIN'
	@$(SIGN) main_collision_rev 2>/dev/null
	./main_collision_rev

run_preload: all
	@echo ""
	@echo "=========================================="
	@echo " 测试 3a: 不使用 PRELOAD (正常运行)"
	@echo "=========================================="
	./main_preload
	@echo ""
	@echo "=========================================="
	@echo " 测试 3b: 使用 PRELOAD 拦截 malloc"
	@echo "=========================================="
	$(PRELOAD_FORCE) $(PRELOAD_ENV)=./hook_malloc$(SO_EXT) ./main_preload

run_dlopen: all
	@echo ""
	@echo "=========================================="
	@echo " 测试 4: RTLD_LOCAL 隔离演示"
	@echo "=========================================="
	./main_dlopen

run_hidden: all
	@echo ""
	@echo "=========================================="
	@echo " 测试 5: -fvisibility=hidden 隔离演示"
	@echo "=========================================="
	./main_hidden
	@echo ""
	@echo "--- libA.dylib (默认) 导出符号:"
	@nm -g libA$(SO_EXT) | grep " T "
	@echo "--- libA_hidden.dylib (hidden) 导出符号:"
	@nm -g libA_hidden$(SO_EXT) | grep " T "

run_all: run_collision run_collision_reverse run_dlopen run_hidden
	@echo ""
	@echo "=========================================="
	@echo " 全部测试完成"
	@echo "=========================================="

clean:
	rm -f *.so *.dylib main_collision main_collision_rev main_preload main_dlopen main_hidden
