// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 hy450-unchained
//
// hy450_btattach: attach the AIC8800D80's Bluetooth controller (H4 on UART1, 1.5 MBd, RTS/CTS) to the kernel's
// hci_uart, so it shows up as hci0 for the Bluetooth HAL (HCI user channel). Android has no hciattach.
//
// Behaviour follows what the mainline Debian image found on this chip (well0nez/allwinner-h713-linux, doc 156):
// the kernel's hci_uart neither resets the controller at attach nor at close, and after a warm reboot the first
// command can go unanswered, so a raw H4 HCI_Reset is sent (every 100 ms, at most 80 times, never in a burst)
// until its Command Complete arrives, before the line discipline takes the port. aic8800_fdrv must be loaded
// first: it powers the chip and uploads the Bluetooth patch.
//
// usage: hy450_btattach [tty]    (default: the ttyS whose device is 2500400.serial)
// Runs in the foreground and holds the port; on SIGTERM it detaches and resets the controller again.

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

#define UART_DEV "2500400.serial"
#define N_HCI 15
#define HCIUARTSETPROTO _IOW('U', 200, int)
#define HCI_UART_H4 0

static volatile sig_atomic_t stop;
static void on_term(int sig) { (void)sig; stop = 1; }

static long now_ms(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000L + t.tv_nsec / 1000000L;
}

static int find_tty(char *out, size_t len) {
    DIR *d = opendir("/sys/class/tty");
    struct dirent *e;
    char link[300], target[256];
    if (!d) return -1;
    while ((e = readdir(d))) {
        if (strncmp(e->d_name, "ttyS", 4)) continue;
        snprintf(link, sizeof(link), "/sys/class/tty/%s/device", e->d_name);
        ssize_t n = readlink(link, target, sizeof(target) - 1);
        if (n <= 0) continue;
        target[n] = 0;
        if (strstr(target, UART_DEV)) {
            snprintf(out, len, "/dev/%s", e->d_name);
            closedir(d);
            return 0;
        }
    }
    closedir(d);
    return -1;
}

static int open_uart(const char *path) {
    int fd = open(path, O_RDWR | O_NOCTTY | O_NONBLOCK);
    struct termios t;
    if (fd < 0) return -1;
    if (tcgetattr(fd, &t)) { close(fd); return -1; }
    cfmakeraw(&t);
    t.c_cflag = CS8 | CREAD | CLOCAL | CRTSCTS;
    cfsetispeed(&t, B1500000);
    cfsetospeed(&t, B1500000);
    if (tcsetattr(fd, TCSANOW, &t)) { close(fd); return -1; }
    tcflush(fd, TCIOFLUSH);
    return fd;
}

// read whatever arrives within ms milliseconds into buf (appending), return bytes read
static size_t read_for(int fd, unsigned char *buf, size_t have, size_t cap, int ms) {
    long end = now_ms() + ms;
    size_t got = 0;
    for (;;) {
        long left = end - now_ms();
        if (left <= 0 || have + got >= cap) break;
        struct pollfd p = { .fd = fd, .events = POLLIN };
        if (poll(&p, 1, (int)left) <= 0) break;
        ssize_t n = read(fd, buf + have + got, cap - have - got);
        if (n <= 0) break;
        got += (size_t)n;
    }
    return got;
}

// Command Complete for HCI_Reset: 04 0e 04 <ncmd> 03 0c <status>
static int find_reset_done(const unsigned char *b, size_t n, int *status) {
    for (size_t i = 0; i + 7 <= n; i++)
        if (b[i] == 0x04 && b[i + 1] == 0x0e && b[i + 2] == 0x04 && b[i + 4] == 0x03 && b[i + 5] == 0x0c) {
            *status = b[i + 6];
            return 1;
        }
    return 0;
}

static int hci_reset(int fd, int abortable) {
    static const unsigned char reset[] = { 0x01, 0x03, 0x0c, 0x00 };
    unsigned char buf[4096];
    size_t have = 0;
    int status;
    for (int try = 1; try <= 80 && !(abortable && stop); try++) {
        if (write(fd, reset, sizeof(reset)) != (ssize_t)sizeof(reset) && errno != EAGAIN) return -1;
        have += read_for(fd, buf, have, sizeof(buf), 100);
        if (find_reset_done(buf, have, &status)) {
            unsigned char drain[512];
            read_for(fd, drain, 0, sizeof(drain), 1000);   // late answers to earlier tries
            fprintf(stderr, "hy450_btattach: reset answered on try %d, status 0x%02x\n", try, status);
            return 0;
        }
        if (have > sizeof(buf) - 64) {                     // keep only the tail
            memmove(buf, buf + have - 16, 16);
            have = 16;
        }
    }
    fprintf(stderr, "hy450_btattach: no answer to HCI_Reset\n");
    return -1;
}

int main(int argc, char **argv) {
    char tty[300];
    int fd, ldisc = N_HCI, proto = HCI_UART_H4, tty_ldisc = 0;
    struct sigaction sa = { .sa_handler = on_term };

    if (argc > 1) snprintf(tty, sizeof(tty), "%s", argv[1]);
    else if (find_tty(tty, sizeof(tty))) { fprintf(stderr, "hy450_btattach: no ttyS on " UART_DEV "\n"); return 2; }
    sigaction(SIGTERM, &sa, NULL);
    sigaction(SIGINT, &sa, NULL);

    fd = open_uart(tty);
    if (fd < 0) { fprintf(stderr, "hy450_btattach: %s: %s\n", tty, strerror(errno)); return 2; }
    if (hci_reset(fd, 1)) return 1;                           // init restarts the service

    if (ioctl(fd, TIOCSETD, &ldisc) || ioctl(fd, HCIUARTSETPROTO, proto)) {
        fprintf(stderr, "hy450_btattach: attach failed: %s (hci_uart loaded?)\n", strerror(errno));
        return 1;
    }
    fprintf(stderr, "hy450_btattach: %s attached (H4, 1500000, flow)\n", tty);
    while (!stop) pause();

    ioctl(fd, TIOCSETD, &tty_ldisc);                       // back to N_TTY, then leave a clean controller
    hci_reset(fd, 0);
    close(fd);
    return 0;
}
