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
#import <sys/statvfs.h>
#import <sys/xattr.h>
#import <termios.h>
#import <time.h>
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
static uint8_t g_open_path[4096];
static uint32_t g_open_path_len = 0;
static BOOL g_open_path_ready = NO;

@interface BloodmacOpenHandler : NSObject
- (void)handleOpenDocuments:(NSAppleEventDescriptor *)event withReplyEvent:(NSAppleEventDescriptor *)reply;
@end

@implementation BloodmacOpenHandler
- (void)handleOpenDocuments:(NSAppleEventDescriptor *)event withReplyEvent:(NSAppleEventDescriptor *)reply {
    (void)reply;
    NSAppleEventDescriptor *direct = [event paramDescriptorForKeyword:0x2d2d2d2d]; // '----' keyDirectObject
    if (direct == nil) return;
    NSAppleEventDescriptor *item = (direct.descriptorType == 0x6c697374) // 'list' typeAEList
        ? [direct descriptorAtIndex:1]
        : direct;
    if (item == nil) return;
    NSAppleEventDescriptor *furl = [item coerceToDescriptorType:0x6675726c]; // 'furl' typeFileURL
    if (furl == nil || furl.data == nil) return;
    NSString *urlStr = [[NSString alloc] initWithData:furl.data encoding:NSUTF8StringEncoding];
    if (urlStr == nil) return;
    NSURL *url = [NSURL URLWithString:urlStr];
    if (url == nil || !url.isFileURL || url.path == nil) return;
    const char *utf8 = [url.path UTF8String];
    if (utf8 == NULL) return;
    size_t len = strlen(utf8);
    if (len == 0 || len >= sizeof(g_open_path)) return;
    memcpy(g_open_path, utf8, len);
    g_open_path_len = (uint32_t)len;
    g_open_path_ready = YES;
}
@end

static BloodmacOpenHandler *g_open_handler = nil;

uint64_t bloodmac_is_app_bundle(void) {
    @autoreleasepool {
        NSString *bp = [[NSBundle mainBundle] bundlePath];
        return (bp != nil && [bp hasSuffix:@".app"]) ? 1 : 0;
    }
}

void bloodmac_install_open_handler(void) {
    if (g_open_handler != nil || ![NSThread isMainThread]) return;
    @autoreleasepool {
        g_open_handler = [[BloodmacOpenHandler alloc] init];
        [[NSAppleEventManager sharedAppleEventManager]
            setEventHandler:g_open_handler
                andSelector:@selector(handleOpenDocuments:withReplyEvent:)
              forEventClass:0x61657674  // 'aevt' kCoreEventClass
                 andEventID:0x6f646f63]; // 'odoc' kAEOpenDocuments
    }
}

uint64_t bloodmac_open_file_poll(void) {
    if (!g_open_path_ready) return 0;
    g_open_path_ready = NO;
    return (uint64_t)g_open_path_len;
}

uint64_t bloodmac_open_file_byte(uint64_t index) {
    if (index < g_open_path_len) return (uint64_t)g_open_path[index];
    return 0;
}

#define NAT_MAX_SOCKS 16
static int g_nat_udp[NAT_MAX_SOCKS] = {-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1};
static int g_nat_tcp[NAT_MAX_SOCKS] = {-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1};
static uint8_t g_nat_tx[1500];
static uint32_t g_nat_tx_len = 0;
static uint8_t g_nat_rx[1500];
static uint32_t g_nat_rx_len = 0;

#define AFP_BUF_MAX 65536
static char g_afp_root[PATH_MAX];
static uint32_t g_afp_root_len = 0;
static char g_afp_p1[2048];
static uint32_t g_afp_p1_len = 0;
static char g_afp_p2[2048];
static uint32_t g_afp_p2_len = 0;
static uint8_t g_afp_buf[AFP_BUF_MAX];
static uint32_t g_afp_buf_len = 0;

#define DISK_PAGE_SIZE 65536
static char g_disk_path[4096];
static uint32_t g_disk_path_len = 0;
static int g_disk_fd = -1;
static uint64_t g_disk_size = 0;
static uint8_t g_disk_page[DISK_PAGE_SIZE];
static uint32_t g_disk_wlen = 0;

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

uint64_t bloodmac_pick_file(void) {
    g_pick_out_len = 0;
    if (![NSThread isMainThread]) return 0;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = YES;
        panel.canChooseDirectories = NO;
        panel.allowsMultipleSelection = NO;
        panel.title = @"Insert Floppy Disk Image";
        panel.prompt = @"Insert";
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

uint64_t bloodmac_pick_cdrom(void) {
    g_pick_out_len = 0;
    if (![NSThread isMainThread]) return 0;
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = YES;
        panel.canChooseDirectories = NO;
        panel.allowsMultipleSelection = NO;
        panel.title = @"Insert CD-ROM Image (.iso / .toast / .cdr)";
        panel.prompt = @"Insert CD";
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

// Strictly confined host-directory backend for clean-room AFP 2.2 over TCP (10.0.2.2:548).
static int afp_valid_rel(const char *rel) {
    if (!rel) return 0;
    if (rel[0] == '\0') return 1; // volume root
    if (rel[0] == '/') return 0;
    const char *p = rel;
    while (*p) {
        const char *slash = strchr(p, '/');
        size_t seg_len = slash ? (size_t)(slash - p) : strlen(p);
        if (seg_len == 0 || seg_len > 255) return 0;
        if ((seg_len == 1 && p[0] == '.') || (seg_len == 2 && p[0] == '.' && p[1] == '.')) return 0;
        if (p[0] == '.') return 0; // block hidden dotfiles and AppleDouble sidecars
        if (!slash) break;
        p = slash + 1;
    }
    return 1;
}

static int afp_resolve(const char *rel, char *out, size_t outsz, int allow_missing_leaf) {
    if (g_afp_root_len == 0 || !afp_valid_rel(rel)) return 0;
    if (rel[0] == '\0') {
        if (g_afp_root_len + 1 > outsz) return 0;
        memcpy(out, g_afp_root, g_afp_root_len + 1);
        return 1;
    }
    char cur[PATH_MAX];
    if (g_afp_root_len + 1 > sizeof(cur)) return 0;
    memcpy(cur, g_afp_root, g_afp_root_len + 1);
    const char *p = rel;
    while (*p) {
        const char *slash = strchr(p, '/');
        size_t seg_len = slash ? (size_t)(slash - p) : strlen(p);
        size_t cur_len = strlen(cur);
        if (cur_len + 1 + seg_len + 1 > sizeof(cur)) return 0;
        cur[cur_len] = '/';
        memcpy(cur + cur_len + 1, p, seg_len);
        cur[cur_len + 1 + seg_len] = '\0';
        struct stat st;
        if (lstat(cur, &st) == 0) {
            if (S_ISLNK(st.st_mode)) return 0; // never follow symlinks
            if (slash && !S_ISDIR(st.st_mode)) return 0;
        } else {
            if (slash || !allow_missing_leaf) return 0;
        }
        if (!slash) break;
        p = slash + 1;
    }
    size_t final_len = strlen(cur);
    if (final_len + 1 > outsz) return 0;
    memcpy(out, cur, final_len + 1);
    return 1;
}

static void afp_put_be32(uint8_t *dst, uint32_t v) {
    dst[0] = (uint8_t)((v >> 24) & 0xff);
    dst[1] = (uint8_t)((v >> 16) & 0xff);
    dst[2] = (uint8_t)((v >> 8) & 0xff);
    dst[3] = (uint8_t)(v & 0xff);
}

static uint32_t afp_epoch_2000(time_t t) {
    int64_t diff = (int64_t)t - 946684800LL;
    if (diff < -2147483647LL) diff = -2147483647LL;
    if (diff > 2147483647LL) diff = 2147483647LL;
    return (uint32_t)(int32_t)diff;
}

static void afp_default_finfo(const char *path, uint8_t finfo[32]) {
    memset(finfo, 0, 32);
    ssize_t xn = getxattr(path, "com.apple.FinderInfo", finfo, 32, 0, XATTR_NOFOLLOW);
    if (xn == 32) return;
    memset(finfo, 0, 32);
    const char *dot = strrchr(path, '.');
    const char *ft = "????";
    const char *fc = "????";
    if (dot) {
        if (strcasecmp(dot, ".txt") == 0 || strcasecmp(dot, ".md") == 0 ||
            strcasecmp(dot, ".c") == 0 || strcasecmp(dot, ".h") == 0 ||
            strcasecmp(dot, ".blood") == 0) {
            ft = "TEXT"; fc = "ttxt";
        } else if (strcasecmp(dot, ".sit") == 0 || strcasecmp(dot, ".hqx") == 0) {
            ft = "SIT!"; fc = "SIT!";
        } else if (strcasecmp(dot, ".img") == 0 || strcasecmp(dot, ".dsk") == 0 ||
                   strcasecmp(dot, ".image") == 0) {
            ft = "dImg"; fc = "ddsk";
        } else if (strcasecmp(dot, ".bin") == 0) {
            ft = "BINA"; fc = "hDmp";
        } else if (strcasecmp(dot, ".pict") == 0 || strcasecmp(dot, ".pct") == 0) {
            ft = "PICT"; fc = "ttxt";
        }
    }
    memcpy(finfo, ft, 4);
    memcpy(finfo + 4, fc, 4);
}

uint64_t bloodmac_afp_root_set(void) {
    g_afp_root[0] = '\0';
    g_afp_root_len = 0;
    if (g_share_dir_len == 0) return 0;
    char resolved[PATH_MAX];
    if (!realpath(g_share_dir, resolved)) return 0;
    struct stat st;
    if (stat(resolved, &st) != 0 || !S_ISDIR(st.st_mode)) return 0;
    size_t len = strlen(resolved);
    if (len == 0 || len >= sizeof(g_afp_root)) return 0;
    while (len > 1 && resolved[len - 1] == '/') resolved[--len] = '\0';
    memcpy(g_afp_root, resolved, len + 1);
    g_afp_root_len = (uint32_t)len;
    return 1;
}

void bloodmac_afp_p1_reset(void) { g_afp_p1_len = 0; g_afp_p1[0] = '\0'; }
void bloodmac_afp_p1_byte(uint64_t byte) {
    if (g_afp_p1_len + 1 < sizeof(g_afp_p1) && byte != 0 && byte < 256) {
        g_afp_p1[g_afp_p1_len++] = (char)byte;
        g_afp_p1[g_afp_p1_len] = '\0';
    }
}
void bloodmac_afp_p2_reset(void) { g_afp_p2_len = 0; g_afp_p2[0] = '\0'; }
void bloodmac_afp_p2_byte(uint64_t byte) {
    if (g_afp_p2_len + 1 < sizeof(g_afp_p2) && byte != 0 && byte < 256) {
        g_afp_p2[g_afp_p2_len++] = (char)byte;
        g_afp_p2[g_afp_p2_len] = '\0';
    }
}
void bloodmac_afp_data_reset(void) { g_afp_buf_len = 0; }
void bloodmac_afp_data_push(uint64_t byte) {
    if (g_afp_buf_len < AFP_BUF_MAX) g_afp_buf[g_afp_buf_len++] = (uint8_t)(byte & 0xff);
}
uint64_t bloodmac_afp_data_byte(uint64_t idx) {
    if (idx < g_afp_buf_len) return (uint64_t)g_afp_buf[idx];
    return 0;
}

static int afp_open_fork_path(const char *full, int is_rsrc, char *out, size_t outsz) {
    if (!is_rsrc) {
        size_t n = strlen(full);
        if (n + 1 > outsz) return 0;
        memcpy(out, full, n + 1);
        return 1;
    }
    int n = snprintf(out, outsz, "%s/..namedfork/rsrc", full);
    return (n > 0 && (size_t)n < outsz) ? 1 : 0;
}

uint64_t bloodmac_afp_op(uint64_t op, uint64_t a1, uint64_t a2, uint64_t a3) {
    char full[PATH_MAX];
    char full2[PATH_MAX];
    char fpath[PATH_MAX + 32];
    if (op == 1) { // STAT
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0;
        struct stat st;
        if (lstat(full, &st) != 0 || S_ISLNK(st.st_mode)) return 0;
        memset(g_afp_buf, 0, 64);
        g_afp_buf_len = 64;
        uint32_t dlen = 0, rlen = 0, offspring = 0;
        uint64_t kind = 0;
        if (S_ISREG(st.st_mode)) {
            kind = 1;
            dlen = st.st_size > 0x7fffffff ? 0x7fffffffU : (uint32_t)st.st_size;
            if (afp_open_fork_path(full, 1, fpath, sizeof(fpath))) {
                struct stat rst;
                if (stat(fpath, &rst) == 0 && rst.st_size > 0) {
                    rlen = rst.st_size > 0x7fffffff ? 0x7fffffffU : (uint32_t)rst.st_size;
                }
            }
            afp_default_finfo(full, g_afp_buf + 20);
        } else if (S_ISDIR(st.st_mode)) {
            kind = 2;
            DIR *d = opendir(full);
            if (d) {
                struct dirent *ent;
                while ((ent = readdir(d)) != NULL && offspring < 65535) {
                    if (ent->d_name[0] == '.') continue;
                    int cn = snprintf(fpath, sizeof(fpath), "%s/%s", full, ent->d_name);
                    if (cn <= 0 || (size_t)cn >= sizeof(fpath)) continue;
                    struct stat cst;
                    if (lstat(fpath, &cst) == 0 && (S_ISREG(cst.st_mode) || S_ISDIR(cst.st_mode))) offspring++;
                }
                closedir(d);
            }
            ssize_t xn = getxattr(full, "com.apple.FinderInfo", g_afp_buf + 20, 32, 0, XATTR_NOFOLLOW);
            if (xn != 32) memset(g_afp_buf + 20, 0, 32);
        } else {
            return 0;
        }
        afp_put_be32(g_afp_buf + 0, dlen);
        afp_put_be32(g_afp_buf + 4, rlen);
        afp_put_be32(g_afp_buf + 8, afp_epoch_2000(st.st_birthtimespec.tv_sec ? st.st_birthtimespec.tv_sec : st.st_mtime));
        afp_put_be32(g_afp_buf + 12, afp_epoch_2000(st.st_mtime));
        afp_put_be32(g_afp_buf + 16, offspring);
        afp_put_be32(g_afp_buf + 52, afp_epoch_2000(time(NULL)));
        return kind;
    }
    if (op == 2) { // LIST
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0;
        DIR *d = opendir(full);
        if (!d) return 0;
        char names[512][256];
        uint32_t count = 0;
        struct dirent *ent;
        while ((ent = readdir(d)) != NULL && count < 512) {
            if (ent->d_name[0] == '.') continue;
            size_t nlen = strlen(ent->d_name);
            if (nlen == 0 || nlen > 250) continue;
            int cn = snprintf(fpath, sizeof(fpath), "%s/%s", full, ent->d_name);
            if (cn <= 0 || (size_t)cn >= sizeof(fpath)) continue;
            struct stat cst;
            if (lstat(fpath, &cst) != 0 || !(S_ISREG(cst.st_mode) || S_ISDIR(cst.st_mode))) continue;
            memcpy(names[count], ent->d_name, nlen + 1);
            count++;
        }
        closedir(d);
        if (count > 1) qsort(names, count, sizeof(names[0]), cmp_share_names);
        uint32_t pos = 0;
        for (uint32_t i = 0; i < count; i++) {
            size_t nlen = strlen(names[i]);
            if (pos + 1 + nlen >= AFP_BUF_MAX) break;
            g_afp_buf[pos++] = (uint8_t)nlen;
            memcpy(g_afp_buf + pos, names[i], nlen);
            pos += (uint32_t)nlen;
        }
        g_afp_buf_len = pos;
        return (uint64_t)pos;
    }
    if (op == 3) { // READ (a1=is_rsrc, a2=offset, a3=count)
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0x100000000ULL;
        if (!afp_open_fork_path(full, a1 != 0, fpath, sizeof(fpath))) return 0x100000000ULL;
        uint32_t req = a3 > AFP_BUF_MAX ? AFP_BUF_MAX : (uint32_t)a3;
        int fd = open(fpath, O_RDONLY | O_CLOEXEC);
        if (fd < 0) {
            if (a1 != 0 && errno == ENOENT) { g_afp_buf_len = 0; return 0; }
            return 0x100000000ULL;
        }
        ssize_t n = pread(fd, g_afp_buf, req, (off_t)a2);
        close(fd);
        if (n < 0) { g_afp_buf_len = 0; return 0x100000000ULL; }
        g_afp_buf_len = (uint32_t)n;
        return (uint64_t)n;
    }
    if (op == 4) { // WRITE (a1=is_rsrc, a2=offset, a3=from_eof)
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0xffffffffffffffffULL;
        if (!afp_open_fork_path(full, a1 != 0, fpath, sizeof(fpath))) return 0xffffffffffffffffULL;
        int fd = open(fpath, O_RDWR | O_CLOEXEC);
        if (fd < 0 && a1 != 0) fd = open(fpath, O_RDWR | O_CREAT | O_CLOEXEC, 0644);
        if (fd < 0) return 0xffffffffffffffffULL;
        off_t off = (off_t)a2;
        if (a3 != 0) {
            off_t end = lseek(fd, 0, SEEK_END);
            if (end < 0) { close(fd); return 0xffffffffffffffffULL; }
            off = end + (off_t)(int64_t)a2;
            if (off < 0) off = 0;
        }
        ssize_t n = g_afp_buf_len > 0 ? pwrite(fd, g_afp_buf, g_afp_buf_len, off) : 0;
        close(fd);
        if (n < 0) return 0xffffffffffffffffULL;
        return (uint64_t)(off + n);
    }
    if (op == 5) { // TRUNCATE (a1=is_rsrc, a2=new_size)
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0;
        if (!afp_open_fork_path(full, a1 != 0, fpath, sizeof(fpath))) return 0;
        int fd = open(fpath, O_RDWR | O_CLOEXEC);
        if (fd < 0) return (a1 != 0 && a2 == 0) ? 1 : 0;
        int rc = ftruncate(fd, (off_t)a2);
        close(fd);
        return rc == 0 ? 1 : 0;
    }
    if (op == 6) { // CREATE_FILE (a1=hard/overwrite)
        if (g_afp_p1_len == 0 || !afp_resolve(g_afp_p1, full, sizeof(full), 1)) return 2;
        int flags = O_RDWR | O_CREAT | O_CLOEXEC | (a1 ? O_TRUNC : O_EXCL);
        int fd = open(full, flags, 0644);
        if (fd < 0) return (errno == EEXIST) ? 1 : 2;
        close(fd);
        return 0;
    }
    if (op == 7) { // CREATE_DIR
        if (g_afp_p1_len == 0 || !afp_resolve(g_afp_p1, full, sizeof(full), 1)) return 2;
        if (mkdir(full, 0755) != 0) return (errno == EEXIST) ? 1 : 2;
        return 0;
    }
    if (op == 8) { // DELETE
        if (g_afp_p1_len == 0 || !afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 1;
        struct stat st;
        if (lstat(full, &st) != 0) return 1;
        if (S_ISDIR(st.st_mode)) {
            if (rmdir(full) == 0) return 0;
            return (errno == ENOTEMPTY || errno == EEXIST) ? 2 : 3;
        }
        return unlink(full) == 0 ? 0 : 3;
    }
    if (op == 9) { // RENAME (p1 -> p2)
        if (g_afp_p1_len == 0 || g_afp_p2_len == 0) return 3;
        if (!afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 2;
        if (!afp_resolve(g_afp_p2, full2, sizeof(full2), 1)) return 3;
        struct stat st2;
        if (lstat(full2, &st2) == 0) return 1; // target exists
        return rename(full, full2) == 0 ? 0 : 3;
    }
    if (op == 10) { // SET_FINFO
        if (g_afp_buf_len < 32 || !afp_resolve(g_afp_p1, full, sizeof(full), 0)) return 0;
        return setxattr(full, "com.apple.FinderInfo", g_afp_buf, 32, 0, XATTR_NOFOLLOW) == 0 ? 1 : 0;
    }
    if (op == 11) { // VOL_STAT
        if (g_afp_root_len == 0) return 0;
        struct statvfs sv;
        uint32_t free_b = 0x40000000U, total_b = 0x7fffffffU;
        if (statvfs(g_afp_root, &sv) == 0) {
            uint64_t f = (uint64_t)sv.f_bavail * (uint64_t)sv.f_frsize;
            uint64_t t = (uint64_t)sv.f_blocks * (uint64_t)sv.f_frsize;
            free_b = f > 0x7fffffffULL ? 0x7fffffffU : (uint32_t)f;
            total_b = t > 0x7fffffffULL ? 0x7fffffffU : (uint32_t)t;
        }
        g_afp_buf_len = 12;
        afp_put_be32(g_afp_buf + 0, free_b);
        afp_put_be32(g_afp_buf + 4, total_b);
        afp_put_be32(g_afp_buf + 8, afp_epoch_2000(time(NULL)));
        return 1;
    }
    return 0;
}

void bloodmac_disk_path_reset(void) {
    g_disk_path_len = 0;
    g_disk_path[0] = '\0';
}

void bloodmac_disk_path_byte(uint64_t byte) {
    if (g_disk_path_len + 1 < sizeof(g_disk_path) && byte != 0 && byte < 256) {
        g_disk_path[g_disk_path_len++] = (char)byte;
        g_disk_path[g_disk_path_len] = '\0';
    }
}

uint64_t bloodmac_disk_create_sparse(uint64_t total_bytes) {
    close_fd(&g_disk_fd);
    g_disk_size = 0;
    g_disk_wlen = 0;
    if (g_disk_path_len == 0 || total_bytes < 512 || total_bytes > 0xffffffffULL) return 0;
    int fd = open(g_disk_path, O_RDWR | O_CREAT | O_TRUNC | O_CLOEXEC, 0644);
    if (fd < 0) return 0;
    if (ftruncate(fd, (off_t)total_bytes) != 0) {
        close(fd);
        return 0;
    }
    g_disk_fd = fd;
    g_disk_size = total_bytes;
    return 1;
}

void bloodmac_disk_wbuf_reset(void) { g_disk_wlen = 0; }

void bloodmac_disk_wbuf_push8(uint64_t word, uint64_t count) {
    uint32_t n = count > 8 ? 8 : (uint32_t)count;
    for (uint32_t i = 0; i < n && g_disk_wlen < DISK_PAGE_SIZE; i++) {
        g_disk_page[g_disk_wlen++] = (uint8_t)((word >> (i * 8)) & 0xff);
    }
}

uint64_t bloodmac_disk_write_at(uint64_t offset) {
    if (g_disk_fd < 0 || g_disk_wlen == 0 || offset + g_disk_wlen > g_disk_size) {
        g_disk_wlen = 0;
        return 0;
    }
    ssize_t n = pwrite(g_disk_fd, g_disk_page, g_disk_wlen, (off_t)offset);
    uint32_t want = g_disk_wlen;
    g_disk_wlen = 0;
    return (n == (ssize_t)want) ? 1 : 0;
}

uint64_t bloodmac_disk_open_read(void) {
    close_fd(&g_disk_fd);
    g_disk_size = 0;
    g_disk_wlen = 0;
    if (g_disk_path_len == 0) return 0;
    int fd = open(g_disk_path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return 0;
    struct stat st;
    if (fstat(fd, &st) != 0 || !S_ISREG(st.st_mode) || st.st_size < 512 || (uint64_t)st.st_size > 0xffffffffULL) {
        close(fd);
        return 0;
    }
    g_disk_fd = fd;
    g_disk_size = (uint64_t)st.st_size;
    return g_disk_size;
}

uint64_t bloodmac_disk_read_next_page(uint64_t start_page) {
    if (g_disk_fd < 0 || g_disk_size == 0) return 0xffffffffffffffffULL;
    uint64_t total_pages = (g_disk_size + DISK_PAGE_SIZE - 1) / DISK_PAGE_SIZE;
    uint64_t p = start_page;
    while (p < total_pages) {
        off_t off = (off_t)(p * DISK_PAGE_SIZE);
#ifdef SEEK_DATA
        off_t data_off = lseek(g_disk_fd, off, SEEK_DATA);
        if (data_off < 0) {
            if (errno == ENXIO) return 0xffffffffffffffffULL;
            data_off = off;
        }
        if (data_off > off) {
            p = (uint64_t)data_off / DISK_PAGE_SIZE;
            if (p >= total_pages) return 0xffffffffffffffffULL;
            off = (off_t)(p * DISK_PAGE_SIZE);
        }
#endif
        memset(g_disk_page, 0, DISK_PAGE_SIZE);
        size_t want = (g_disk_size - (uint64_t)off >= DISK_PAGE_SIZE) ? DISK_PAGE_SIZE : (size_t)(g_disk_size - (uint64_t)off);
        ssize_t got = pread(g_disk_fd, g_disk_page, want, off);
        if (got <= 0) return 0xffffffffffffffffULL;
        const uint64_t *words = (const uint64_t *)g_disk_page;
        uint64_t acc = 0;
        for (size_t i = 0; i < DISK_PAGE_SIZE / 8; i++) acc |= words[i];
        if (acc != 0) return p;
        p++;
    }
    return 0xffffffffffffffffULL;
}

uint64_t bloodmac_disk_page_u64(uint64_t word_idx) {
    if (word_idx >= DISK_PAGE_SIZE / 8) return 0;
    const uint8_t *p = g_disk_page + word_idx * 8;
    return (uint64_t)p[0] | ((uint64_t)p[1] << 8) | ((uint64_t)p[2] << 16) | ((uint64_t)p[3] << 24) |
           ((uint64_t)p[4] << 32) | ((uint64_t)p[5] << 40) | ((uint64_t)p[6] << 48) | ((uint64_t)p[7] << 56);
}

void bloodmac_disk_close(void) {
    close_fd(&g_disk_fd);
    g_disk_size = 0;
    g_disk_wlen = 0;
}

void bloodmac_hostio_close(void) {
    close_fd(&g_disk_fd);
    g_disk_size = 0;
    g_disk_wlen = 0;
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
    g_afp_root_len = 0;
    g_afp_root[0] = '\0';
    g_afp_buf_len = 0;
}
