/*
 * hy450seed (2026-12-12): seed the kernel CRNG at pre-init, the seedrng way, so Android's first-stage init does
 * not spin ~0.6 s in the kernel's jitter-entropy loop waiting for "crng init done" (no hardware RNG reaches the
 * kernel on the H713, and nothing else seeds it before init).
 *   hy450seed <seed file on hy450_boot>
 * If the file holds >= 32 bytes, they are mixed in and credited (RNDADDENTROPY, 256 bits); then a fresh 512-byte
 * seed is drawn from the now-initialised CRNG (getrandom, non-blocking; GRND_INSECURE when nothing could be
 * credited, i.e. the very first boot) and written back for the next boot. The file is created mode 0600.
 * Static, no libc: raw arm64 syscalls only.
 */
#define SYS_openat 56
#define SYS_close 57
#define SYS_read 63
#define SYS_write 64
#define SYS_ioctl 29
#define SYS_getrandom 278
#define SYS_fsync 82
#define AT_FDCWD -100
#define O_RDONLY 0
#define O_WRONLY 1
#define O_CREAT 0100
#define O_TRUNC 01000
#define RNDADDENTROPY 0x40085203
#define GRND_NONBLOCK 1
#define GRND_INSECURE 4

static long sc(long n, long a, long b, long c, long d)
{
	register long x8 __asm__("x8") = n;
	register long x0 __asm__("x0") = a;
	register long x1 __asm__("x1") = b;
	register long x2 __asm__("x2") = c;
	register long x3 __asm__("x3") = d;
	__asm__ volatile("svc 0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3) : "memory");
	return x0;
}

static struct {
	int entropy_count;
	int buf_size;
	unsigned char buf[512];
} ent;

static unsigned char fresh[512];

static void say(const char *s)
{
	int fd = sc(SYS_openat, AT_FDCWD, (long)"/dev/kmsg", O_WRONLY, 0);
	int n = 0;

	if (fd < 0)
		return;
	while (s[n])
		n++;
	sc(SYS_write, fd, (long)s, n, 0);
	sc(SYS_close, fd, 0, 0, 0);
}

int main(int argc, char **argv)
{
	int fd, rnd, credited = 0;
	long n, got = 0;

	if (argc < 2)
		return 2;
	fd = sc(SYS_openat, AT_FDCWD, (long)argv[1], O_RDONLY, 0);
	if (fd >= 0) {
		while (got < (long)sizeof(ent.buf) &&
		       (n = sc(SYS_read, fd, (long)ent.buf + got, sizeof(ent.buf) - got, 0)) > 0)
			got += n;
		sc(SYS_close, fd, 0, 0, 0);
	}
	if (got >= 32) {
		ent.entropy_count = 256;
		ent.buf_size = got;
		rnd = sc(SYS_openat, AT_FDCWD, (long)"/dev/urandom", O_WRONLY, 0);
		if (rnd >= 0) {
			credited = sc(SYS_ioctl, rnd, RNDADDENTROPY, (long)&ent, 0) == 0;
			sc(SYS_close, rnd, 0, 0, 0);
		}
	}
	for (got = 0; got < (long)sizeof(fresh); got += n) {
		n = sc(SYS_getrandom, (long)fresh + got, sizeof(fresh) - got,
		       credited ? GRND_NONBLOCK : GRND_INSECURE, 0);
		if (n <= 0)
			break;
	}
	if (got == sizeof(fresh)) {
		fd = sc(SYS_openat, AT_FDCWD, (long)argv[1], O_WRONLY | O_CREAT | O_TRUNC, 0600);
		if (fd >= 0) {
			sc(SYS_write, fd, (long)fresh, sizeof(fresh), 0);
			sc(SYS_fsync, fd, 0, 0, 0);
			sc(SYS_close, fd, 0, 0, 0);
		}
	}
	say(credited ? "hy450-preinit: CRNG seeded from hy450_boot (256 bits credited), new seed saved\n"
		     : "hy450-preinit: no CRNG seed yet, one saved for the next boot\n");
	return 0;
}

void _start(void)
{
	__asm__ volatile(
		"ldr x0, [sp]\n"
		"add x1, sp, #8\n"
		"bl main\n"
		"mov x8, #93\n"
		"svc 0\n");
}
