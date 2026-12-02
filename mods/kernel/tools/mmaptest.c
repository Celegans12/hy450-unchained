// mmaptest: try mapping a device with a given length/offset; reports success or errno.
// usage: mmaptest /dev/cedar_dev <len_hex> [pgoff_hex]
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>

int main(int argc, char **argv)
{
	if (argc < 3) { fprintf(stderr, "usage: %s dev len_hex [pgoff_hex]\n", argv[0]); return 2; }
	size_t len = strtoul(argv[2], NULL, 16);
	off_t off = (argc > 3 ? strtoul(argv[3], NULL, 16) : 0) * 4096;
	int fd = open(argv[1], O_RDWR);
	if (fd < 0) { printf("open %s: %s\n", argv[1], strerror(errno)); return 1; }
	void *p = mmap(NULL, len, PROT_READ, MAP_SHARED, fd, off);
	if (p == MAP_FAILED) { printf("mmap %s len 0x%zx off 0x%lx: FAILED (%s)\n", argv[1], len, (long)off, strerror(errno)); close(fd); return 1; }
	printf("mmap %s len 0x%zx off 0x%lx: OK\n", argv[1], len, (long)off);
	munmap(p, len); close(fd); return 0;
}
