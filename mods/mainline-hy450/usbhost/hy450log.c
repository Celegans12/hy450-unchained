// SPDX-License-Identifier: Apache-2.0
// hy450log: started by the HY450 pre-init before Android's /init, keeps the kernel log on the USB stick's
// boot partition (ext4 "hy450_boot", which Android never mounts) until the device dies, for boots without a UART.
//   hy450log <block-device> <mountpoint>
// Mounts the device rw, then every 3 s writes the whole kernel ring buffer to <mnt>/hy450-log/dmesg.txt
// (and the first one to dmesg-first.txt), fsync'ed. Uses syscalls only (no /proc, no other binaries), so it
// keeps working after first-stage init has switched root and freed the ramdisk it was started from.
#define _GNU_SOURCE
#include <fcntl.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/klog.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

static int dirfd_log = -1;

// relative to a directory fd opened once at the start: first-stage init later switches root and frees the
// ramdisk this process was started from, after which paths through the old root no longer resolve
// (first version: one snapshot at 7 s, then silence)
static void put(const char *name, const char *buf, int len)
{
	int fd = openat(dirfd_log, name, O_WRONLY | O_CREAT | O_TRUNC, 0644);
	if (fd < 0)
		return;
	while (len > 0) {
		ssize_t n = write(fd, buf, len);
		if (n <= 0)
			break;
		buf += n;
		len -= n;
	}
	fsync(fd);
	close(fd);
}

int main(int argc, char **argv)
{
	char dir[256], msg[128];
	if (argc != 3)
		return 2;
	// Own private mount namespace: Android's first-stage init moves every mount it finds in /proc/mounts into
	// the new root (switch_root.cpp GetMounts + MS_MOVE) and dies (PLOG FATAL) when it cannot - which our mount
	// in the ramdisk caused (2026-12-05, two runs). In a private namespace init never sees this mount.
	if (unshare(CLONE_NEWNS) != 0 || mount(NULL, "/", NULL, MS_REC | MS_PRIVATE, NULL) != 0) {
		perror("hy450log: private mount namespace");
		return 1;
	}
	if (mount(argv[1], argv[2], "ext4", MS_NOATIME, "") != 0) {
		perror("hy450log: mount");
		return 1;
	}
	snprintf(dir, sizeof(dir), "%s/hy450-log", argv[2]);
	mkdir(dir, 0755);
	dirfd_log = open(dir, O_RDONLY | O_DIRECTORY);
	if (dirfd_log < 0) {
		perror("hy450log: open dir");
		return 1;
	}
	int size = klogctl(10 /* SYSLOG_ACTION_SIZE_BUFFER */, NULL, 0);
	if (size <= 0)
		size = 1 << 20;
	char *buf = malloc(size);
	if (!buf)
		return 1;
	for (int i = 0;; i++) {
		int n = klogctl(3 /* SYSLOG_ACTION_READ_ALL */, buf, size);
		if (n > 0) {
			put("dmesg.txt", buf, n);
			if (i == 0)
				put("dmesg-first.txt", buf, n);
		}
		int m = snprintf(msg, sizeof(msg), "round %d, klog %d bytes\n", i, n);
		put("rounds.txt", msg, m);
		sync();
		sleep(3);
	}
}
