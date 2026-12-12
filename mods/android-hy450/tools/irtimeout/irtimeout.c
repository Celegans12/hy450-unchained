/*
 * irtimeout (2026-12-12): read/set the IR receiver's idle timeout through LIRC (re/smooth/REPORT.md item 1).
 * rc-core's default 125 ms delays every NEC key-down until the trailer space times out, and key-up by
 * timeout + 110 ms; 20 ms keeps a 4x margin over NEC's longest in-frame space (4.5 ms).
 *   irtimeout [microseconds, default 20000] [device, default /dev/lirc0]      (root)
 */
#include <fcntl.h>
#include <linux/lirc.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <unistd.h>

int main(int argc, char **argv)
{
	const char *dev = argc > 2 ? argv[2] : "/dev/lirc0";
	unsigned int us = argc > 1 ? strtoul(argv[1], NULL, 0) : 20000, cur = 0;
	int fd = open(dev, O_RDONLY | O_CLOEXEC);

	if (fd < 0) {
		perror(dev);
		return 1;
	}
	if (ioctl(fd, LIRC_GET_REC_TIMEOUT, &cur) == 0)
		printf("timeout was %u us\n", cur);
	if (ioctl(fd, LIRC_SET_REC_TIMEOUT, &us) != 0) {
		perror("LIRC_SET_REC_TIMEOUT");
		return 1;
	}
	if (ioctl(fd, LIRC_GET_REC_TIMEOUT, &cur) == 0)
		printf("timeout now %u us\n", cur);
	close(fd);
	return 0;
}
