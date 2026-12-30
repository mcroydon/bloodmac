#import <AppKit/AppKit.h>
#import <arpa/inet.h>
#import <errno.h>
#import <fcntl.h>
#import <netinet/in.h>
#import <stdint.h>
#import <stdio.h>
#import <string.h>
#import <sys/socket.h>
#import <termios.h>
#import <unistd.h>
#import <util.h>

// Localhost-only host I/O shims for Bloodmac:
// - Z8530 SCC serial bridge (macOS PTY or 127.0.0.1 TCP listener)
// - NuBus DP8390 Ethernet UDP loopback bridge (127.0.0.1)
// - Host clipboard paste (bounded ASCII text)

static int g_serial_pty = -1;
static int g_serial_listen = -1;
static int g_serial_client = -1;

static int g_eth_sock = -1;
static struct sockaddr_in g_eth_peer;
static uint8_t g_eth_tx[1536];
static uint32_t g_eth_tx_len = 0;
static uint8_t g_eth_rx[1536];
static uint32_t g_eth_rx_len = 0;

static uint8_t g_paste_buf[4096];
static uint32_t g_paste_len = 0;

static void set_nonblock_cloexec(int fd) {
    int flags = fcntl(fd, F_GETFL, 0);
    if (flags >= 0) fcntl(fd, F_SETFL, flags | O_NONBLOCK);
    int fdflags = fcntl(fd, F_GETFD, 0);
    if (fdflags >= 0) fcntl(fd, F_SETFD, fdflags | FD_CLOEXEC);
}

static void close_fd(int *fd) {
    if (*fd >= 0) {
        close(*fd);
        *fd = -1;
    }
}

uint64_t bloodmac_serial_open_pty(void) {
    close_fd(&g_serial_pty);
    close_fd(&g_serial_client);
    close_fd(&g_serial_listen);
    int master = -1, slave = -1;
    char name[256];
    memset(name, 0, sizeof(name));
    if (openpty(&master, &slave, name, NULL, NULL) != 0) return 0;
    struct termios tio;
    if (tcgetattr(slave, &tio) == 0) {
        cfmakeraw(&tio);
        tcsetattr(slave, TCSANOW, &tio);
    }
    close(slave);
    set_nonblock_cloexec(master);
    g_serial_pty = master;
    fprintf(stderr, "bloodmac serial PTY: %s\n", name);
    fflush(stderr);
    return 1;
}

uint64_t bloodmac_serial_open_tcp(uint64_t port) {
    if (port == 0 || port > 65535) return 0;
    close_fd(&g_serial_pty);
    close_fd(&g_serial_client);
    close_fd(&g_serial_listen);
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return 0;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = htons((uint16_t)port);
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 1) != 0) {
        close(fd);
        return 0;
    }
    set_nonblock_cloexec(fd);
    g_serial_listen = fd;
    fprintf(stderr, "bloodmac serial TCP: 127.0.0.1:%llu\n", (unsigned long long)port);
    fflush(stderr);
    return 1;
}

static int active_serial_fd(void) {
    if (g_serial_pty >= 0) return g_serial_pty;
    if (g_serial_client < 0 && g_serial_listen >= 0) {
        int c = accept(g_serial_listen, NULL, NULL);
        if (c >= 0) {
            set_nonblock_cloexec(c);
            g_serial_client = c;
        }
    }
    return g_serial_client;
}

void bloodmac_serial_tx(uint64_t byte) {
    int fd = active_serial_fd();
    if (fd < 0) return;
    uint8_t b = (uint8_t)(byte & 0xff);
    ssize_t n = write(fd, &b, 1);
    if (n < 0 && errno != EAGAIN && errno != EWOULDBLOCK && fd == g_serial_client) {
        close_fd(&g_serial_client);
    }
}

uint64_t bloodmac_serial_rx(void) {
    int fd = active_serial_fd();
    if (fd < 0) return 0x100;
    uint8_t b = 0;
    ssize_t n = read(fd, &b, 1);
    if (n == 1) return (uint64_t)b;
    if (n == 0 && fd == g_serial_client) {
        close_fd(&g_serial_client);
    } else if (n < 0 && errno != EAGAIN && errno != EWOULDBLOCK && fd == g_serial_client) {
        close_fd(&g_serial_client);
    }
    return 0x100;
}

uint64_t bloodmac_eth_open_udp(uint64_t local_port, uint64_t remote_port) {
    if (local_port == 0 || local_port > 65535 || remote_port == 0 || remote_port > 65535) return 0;
    close_fd(&g_eth_sock);
    int fd = socket(AF_INET, SOCK_DGRAM, 0);
    if (fd < 0) return 0;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in local_addr;
    memset(&local_addr, 0, sizeof(local_addr));
    local_addr.sin_family = AF_INET;
    local_addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    local_addr.sin_port = htons((uint16_t)local_port);
    if (bind(fd, (struct sockaddr *)&local_addr, sizeof(local_addr)) != 0) {
        close(fd);
        return 0;
    }
    set_nonblock_cloexec(fd);
    memset(&g_eth_peer, 0, sizeof(g_eth_peer));
    g_eth_peer.sin_family = AF_INET;
    g_eth_peer.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    g_eth_peer.sin_port = htons((uint16_t)remote_port);
    g_eth_sock = fd;
    g_eth_tx_len = 0;
    g_eth_rx_len = 0;
    fprintf(stderr, "bloodmac ethernet UDP: 127.0.0.1:%llu -> 127.0.0.1:%llu\n",
            (unsigned long long)local_port, (unsigned long long)remote_port);
    fflush(stderr);
    return 1;
}

void bloodmac_eth_tx_byte(uint64_t byte) {
    if (g_eth_tx_len < sizeof(g_eth_tx)) {
        g_eth_tx[g_eth_tx_len++] = (uint8_t)(byte & 0xff);
    }
}

void bloodmac_eth_tx_send(void) {
    if (g_eth_sock >= 0 && g_eth_tx_len >= 14 && g_eth_tx_len <= sizeof(g_eth_tx)) {
        (void)sendto(g_eth_sock, g_eth_tx, g_eth_tx_len, 0,
                     (struct sockaddr *)&g_eth_peer, sizeof(g_eth_peer));
    }
    g_eth_tx_len = 0;
}

uint64_t bloodmac_eth_rx_poll(void) {
    if (g_eth_sock < 0) return 0;
    ssize_t n = recvfrom(g_eth_sock, g_eth_rx, sizeof(g_eth_rx), 0, NULL, NULL);
    if (n >= 14 && n <= (ssize_t)sizeof(g_eth_rx)) {
        g_eth_rx_len = (uint32_t)n;
        return (uint64_t)n;
    }
    g_eth_rx_len = 0;
    return 0;
}

uint64_t bloodmac_eth_rx_byte(uint64_t index) {
    if (index < g_eth_rx_len) return (uint64_t)g_eth_rx[index];
    return 0;
}

uint64_t bloodmac_paste_begin(void) {
    g_paste_len = 0;
    @autoreleasepool {
        NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString];
        if (text == nil) return 0;
        const char *utf8 = [text UTF8String];
        if (utf8 == NULL) return 0;
        size_t len = strlen(utf8);
        for (size_t i = 0; i < len && g_paste_len < sizeof(g_paste_buf); i++) {
            uint8_t c = (uint8_t)utf8[i];
            if (c == '\r') {
                g_paste_buf[g_paste_len++] = '\r';
                if (i + 1 < len && utf8[i + 1] == '\n') i++;
            } else if (c == '\n') {
                g_paste_buf[g_paste_len++] = '\r';
            } else if (c == '\t' || (c >= 0x20 && c <= 0x7e)) {
                g_paste_buf[g_paste_len++] = c;
            }
        }
    }
    return (uint64_t)g_paste_len;
}

uint64_t bloodmac_paste_byte(uint64_t index) {
    if (index < g_paste_len) return (uint64_t)g_paste_buf[index];
    return 0;
}

void bloodmac_hostio_close(void) {
    close_fd(&g_serial_pty);
    close_fd(&g_serial_client);
    close_fd(&g_serial_listen);
    close_fd(&g_eth_sock);
    g_eth_tx_len = 0;
    g_eth_rx_len = 0;
    g_paste_len = 0;
}
