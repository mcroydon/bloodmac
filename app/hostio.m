#import <AppKit/AppKit.h>
#import <arpa/inet.h>
#import <dirent.h>
#import <errno.h>
#import <fcntl.h>
#import <netinet/in.h>
#import <poll.h>
#import <stdint.h>
#import <stdio.h>
#import <stdlib.h>
#import <string.h>
#import <sys/socket.h>
#import <sys/stat.h>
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

#define SHARE_MAX_FILES 200
#define SHARE_MAX_RSRC  (4 * 1024 * 1024)
static char g_share_dir[4096];
static uint32_t g_share_dir_len = 0;
static char g_share_names[SHARE_MAX_FILES][256];
static uint32_t g_share_count = 0;
static uint8_t *g_share_rsrc = NULL;
static uint32_t g_share_rsrc_len = 0;

static char g_pick_init[4096];
static uint32_t g_pick_init_len = 0;
static uint8_t g_pick_out[4096];
static uint32_t g_pick_out_len = 0;

#define NAT_MAX_SOCKS 16
static int g_nat_udp[NAT_MAX_SOCKS] = {-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1};
static int g_nat_tcp[NAT_MAX_SOCKS] = {-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1};
static uint8_t g_nat_tx[1500];
static uint32_t g_nat_tx_len = 0;
static uint8_t g_nat_rx[1500];
static uint32_t g_nat_rx_len = 0;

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

static int cmp_share_names(const void *a, const void *b) {
    return strcmp((const char *)a, (const char *)b);
}

void bloodmac_share_path_reset(void) {
    g_share_dir_len = 0;
    g_share_dir[0] = '\0';
}

void bloodmac_share_path_byte(uint64_t byte) {
    if (g_share_dir_len + 1 < sizeof(g_share_dir) && byte != 0 && byte < 256) {
        g_share_dir[g_share_dir_len++] = (char)byte;
        g_share_dir[g_share_dir_len] = '\0';
    }
}

uint64_t bloodmac_share_scan(void) {
    g_share_count = 0;
    if (g_share_dir_len == 0) return 0;
    DIR *d = opendir(g_share_dir);
    if (!d) return 0;
    struct dirent *ent;
    char full[4608];
    while ((ent = readdir(d)) != NULL && g_share_count < SHARE_MAX_FILES) {
        const char *name = ent->d_name;
        if (name[0] == '.') continue; // skip ., .., .DS_Store, ._ AppleDouble sidecars
        size_t nlen = strlen(name);
        if (nlen == 0 || nlen >= sizeof(g_share_names[0])) continue;
        int n = snprintf(full, sizeof(full), "%s/%s", g_share_dir, name);
        if (n <= 0 || (size_t)n >= sizeof(full)) continue;
        struct stat st;
        if (lstat(full, &st) != 0 || !S_ISREG(st.st_mode)) continue;
        memcpy(g_share_names[g_share_count], name, nlen + 1);
        g_share_count++;
    }
    closedir(d);
    if (g_share_count > 1) {
        qsort(g_share_names, g_share_count, sizeof(g_share_names[0]), cmp_share_names);
    }
    return (uint64_t)g_share_count;
}

uint64_t bloodmac_share_name_len(uint64_t index) {
    if (index >= g_share_count) return 0;
    return (uint64_t)strlen(g_share_names[index]);
}

uint64_t bloodmac_share_name_byte(uint64_t index, uint64_t pos) {
    if (index >= g_share_count) return 0;
    size_t len = strlen(g_share_names[index]);
    if (pos >= len) return 0;
    return (uint64_t)(uint8_t)g_share_names[index][pos];
}

uint64_t bloodmac_share_load_rsrc(uint64_t index) {
    if (g_share_rsrc) { free(g_share_rsrc); g_share_rsrc = NULL; }
    g_share_rsrc_len = 0;
    if (index >= g_share_count || g_share_dir_len == 0) return 0;
    char full[4864];
    int n = snprintf(full, sizeof(full), "%s/%s/..namedfork/rsrc", g_share_dir, g_share_names[index]);
    if (n <= 0 || (size_t)n >= sizeof(full)) return 0;
    struct stat st;
    if (stat(full, &st) != 0 || st.st_size <= 0 || (uint64_t)st.st_size > SHARE_MAX_RSRC) return 0;
    int fd = open(full, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return 0;
    uint32_t sz = (uint32_t)st.st_size;
    uint8_t *buf = (uint8_t *)malloc(sz);
    if (!buf) { close(fd); return 0; }
    ssize_t rd = read(fd, buf, sz);
    close(fd);
    if (rd <= 0) { free(buf); return 0; }
    g_share_rsrc = buf;
    g_share_rsrc_len = (uint32_t)rd;
    return (uint64_t)g_share_rsrc_len;
}

uint64_t bloodmac_share_rsrc_byte(uint64_t pos) {
    if (g_share_rsrc && pos < g_share_rsrc_len) return (uint64_t)g_share_rsrc[pos];
    return 0;
}

void bloodmac_pick_folder_init_reset(void) {
    g_pick_init_len = 0;
    g_pick_init[0] = '\0';
}

void bloodmac_pick_folder_init_byte(uint64_t byte) {
    if (g_pick_init_len + 1 < sizeof(g_pick_init) && byte != 0 && byte < 256) {
        g_pick_init[g_pick_init_len++] = (char)byte;
        g_pick_init[g_pick_init_len] = '\0';
    }
}

uint64_t bloodmac_pick_folder(void) {
    g_pick_out_len = 0;
    if (![NSThread isMainThread]) return 0;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = NO;
        panel.canChooseDirectories = YES;
        panel.allowsMultipleSelection = NO;
        panel.canCreateDirectories = NO;
        panel.title = @"Choose Bloodmac ROM & Disk Folder";
        panel.prompt = @"Choose Folder";
        if (g_pick_init_len > 0) {
            NSString *dir = [[NSString alloc] initWithBytes:g_pick_init
                                                     length:g_pick_init_len
                                                   encoding:NSUTF8StringEncoding];
            if (dir != nil) {
                panel.directoryURL = [NSURL fileURLWithPath:dir isDirectory:YES];
            }
        }
        if ([panel runModal] == NSModalResponseOK && panel.URL != nil && panel.URL.path != nil) {
            const char *utf8 = [panel.URL.path UTF8String];
            if (utf8 != NULL) {
                size_t len = strlen(utf8);
                if (len > 0 && len < sizeof(g_pick_out)) {
                    memcpy(g_pick_out, utf8, len);
                    g_pick_out_len = (uint32_t)len;
                }
            }
        }
    }
    return (uint64_t)g_pick_out_len;
}

uint64_t bloodmac_pick_folder_byte(uint64_t index) {
    if (index < g_pick_out_len) return (uint64_t)g_pick_out[index];
    return 0;
}

static int nat_ip_blocked(uint32_t ip) {
    uint8_t a = (uint8_t)(ip >> 24);
    uint8_t b = (uint8_t)((ip >> 16) & 0xff);
    // Block unspecified (0.0.0.0/8), host loopback (127.0.0.0/8), and link-local metadata (169.254.0.0/16).
    return (a == 0 || a == 127 || (a == 169 && b == 254));
}

uint64_t bloodmac_nat_dns_ip(void) {
    FILE *f = fopen("/etc/resolv.conf", "r");
    if (f) {
        char line[256];
        while (fgets(line, sizeof(line), f)) {
            char ipstr[64];
            if (sscanf(line, " nameserver %63s", ipstr) == 1) {
                struct in_addr addr;
                if (inet_pton(AF_INET, ipstr, &addr) == 1) {
                    uint32_t ip = ntohl(addr.s_addr);
                    if (!nat_ip_blocked(ip)) {
                        fclose(f);
                        return (uint64_t)ip;
                    }
                }
            }
        }
        fclose(f);
    }
    return 0x01010101ULL; // 1.1.1.1 fallback
}

void bloodmac_nat_buf_reset(void) { g_nat_tx_len = 0; }

void bloodmac_nat_buf_push(uint64_t byte) {
    if (g_nat_tx_len < sizeof(g_nat_tx)) {
        g_nat_tx[g_nat_tx_len++] = (uint8_t)(byte & 0xff);
    }
}

uint64_t bloodmac_nat_rx_byte(uint64_t index) {
    if (index < g_nat_rx_len) return (uint64_t)g_nat_rx[index];
    return 0;
}

uint64_t bloodmac_nat_udp_send(uint64_t slot, uint64_t dst_ip, uint64_t dst_port) {
    if (slot >= NAT_MAX_SOCKS || dst_port == 0 || dst_port > 65535) return 0;
    if (nat_ip_blocked((uint32_t)dst_ip)) return 0;
    if (g_nat_udp[slot] < 0) {
        int fd = socket(AF_INET, SOCK_DGRAM, 0);
        if (fd < 0) return 0;
        set_nonblock_cloexec(fd);
        g_nat_udp[slot] = fd;
    }
    struct sockaddr_in sin;
    memset(&sin, 0, sizeof(sin));
    sin.sin_family = AF_INET;
    sin.sin_addr.s_addr = htonl((uint32_t)dst_ip);
    sin.sin_port = htons((uint16_t)dst_port);
    ssize_t n = sendto(g_nat_udp[slot], g_nat_tx, g_nat_tx_len, 0, (struct sockaddr *)&sin, sizeof(sin));
    return n >= 0 ? (uint64_t)n : 0;
}

uint64_t bloodmac_nat_udp_recv(uint64_t slot) {
    if (slot >= NAT_MAX_SOCKS || g_nat_udp[slot] < 0) return 0;
    ssize_t n = recvfrom(g_nat_udp[slot], g_nat_rx, sizeof(g_nat_rx), 0, NULL, NULL);
    if (n > 0 && n <= (ssize_t)sizeof(g_nat_rx)) {
        g_nat_rx_len = (uint32_t)n;
        return (uint64_t)n;
    }
    g_nat_rx_len = 0;
    return 0;
}

void bloodmac_nat_udp_close(uint64_t slot) {
    if (slot < NAT_MAX_SOCKS) close_fd(&g_nat_udp[slot]);
}

uint64_t bloodmac_nat_tcp_open(uint64_t slot, uint64_t dst_ip, uint64_t dst_port) {
    if (slot >= NAT_MAX_SOCKS || dst_port == 0 || dst_port > 65535) return 0;
    if (nat_ip_blocked((uint32_t)dst_ip)) return 0;
    close_fd(&g_nat_tcp[slot]);
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return 0;
    int nosig = 1;
    setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &nosig, sizeof(nosig));
    set_nonblock_cloexec(fd);
    struct sockaddr_in sin;
    memset(&sin, 0, sizeof(sin));
    sin.sin_family = AF_INET;
    sin.sin_addr.s_addr = htonl((uint32_t)dst_ip);
    sin.sin_port = htons((uint16_t)dst_port);
    int rc = connect(fd, (struct sockaddr *)&sin, sizeof(sin));
    if (rc != 0 && errno != EINPROGRESS) {
        close(fd);
        return 0;
    }
    g_nat_tcp[slot] = fd;
    return 1;
}

uint64_t bloodmac_nat_tcp_poll(uint64_t slot) {
    if (slot >= NAT_MAX_SOCKS || g_nat_tcp[slot] < 0) return 2;
    struct pollfd pfd;
    pfd.fd = g_nat_tcp[slot];
    pfd.events = POLLOUT;
    pfd.revents = 0;
    int rc = poll(&pfd, 1, 0);
    if (rc <= 0) return 0;
    if (pfd.revents & (POLLERR | POLLHUP | POLLNVAL)) return 2;
    int err = 0;
    socklen_t elen = sizeof(err);
    if (getsockopt(g_nat_tcp[slot], SOL_SOCKET, SO_ERROR, &err, &elen) != 0 || err != 0) return 2;
    return 1;
}

uint64_t bloodmac_nat_tcp_send(uint64_t slot) {
    if (slot >= NAT_MAX_SOCKS || g_nat_tcp[slot] < 0 || g_nat_tx_len == 0) return 0;
    ssize_t n = send(g_nat_tcp[slot], g_nat_tx, g_nat_tx_len, 0);
    return n > 0 ? (uint64_t)n : 0;
}

uint64_t bloodmac_nat_tcp_recv(uint64_t slot) {
    if (slot >= NAT_MAX_SOCKS || g_nat_tcp[slot] < 0) return 0xffff;
    ssize_t n = recv(g_nat_tcp[slot], g_nat_rx, 1400, 0);
    if (n > 0) {
        g_nat_rx_len = (uint32_t)n;
        return (uint64_t)n;
    }
    if (n == 0) return 0xffff; // EOF
    if (errno == EAGAIN || errno == EWOULDBLOCK) return 0;
    return 0xffff;
}

void bloodmac_nat_tcp_close(uint64_t slot) {
    if (slot < NAT_MAX_SOCKS) close_fd(&g_nat_tcp[slot]);
}

void bloodmac_hostio_close(void) {
    close_fd(&g_serial_pty);
    close_fd(&g_serial_client);
    close_fd(&g_serial_listen);
    close_fd(&g_eth_sock);
    for (int i = 0; i < NAT_MAX_SOCKS; i++) {
        close_fd(&g_nat_udp[i]);
        close_fd(&g_nat_tcp[i]);
    }
    g_nat_tx_len = 0;
    g_nat_rx_len = 0;
    g_eth_tx_len = 0;
    g_eth_rx_len = 0;
    if (g_share_rsrc) { free(g_share_rsrc); g_share_rsrc = NULL; }
    g_share_rsrc_len = 0;
    g_share_count = 0;
}
