// memchurn: allocate (mmap), touch, and free (munmap) a block N times; prints ms total.
// Measures page allocation + freeing cost (init_on_free zeroes every freed page).
// usage: memchurn <MB> <rounds>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/mman.h>

static double now_ms(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}

int main(int argc, char **argv)
{
	size_t mb = argc > 1 ? strtoul(argv[1], NULL, 10) : 64;
	int rounds = argc > 2 ? atoi(argv[2]) : 50;
	size_t len = mb << 20;
	double t0 = now_ms();
	for (int r = 0; r < rounds; r++) {
		char *p = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
		if (p == MAP_FAILED) { perror("mmap"); return 1; }
		for (size_t i = 0; i < len; i += 4096)
			p[i] = (char)r;            /* fault every page in */
		munmap(p, len);                    /* pages go back to the allocator */
	}
	double ms = now_ms() - t0;
	printf("memchurn %zu MB x %d: %.0f ms (%.1f MB/s)\n", mb, rounds, ms, mb * rounds * 1000.0 / ms);
	return 0;
}
