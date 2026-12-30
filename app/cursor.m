#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <math.h>
#import <stdint.h>
#import <string.h>

static uint8_t g_drop_buf[4096];
static uint32_t g_drop_len = 0;
static BOOL g_drop_ready = NO;
static BOOL g_drop_installed = NO;

static NSDragOperation bloodmac_dragging_entered(id self, SEL _cmd, id<NSDraggingInfo> sender) {
    (void)self; (void)_cmd;
    NSPasteboard *pb = [sender draggingPasteboard];
    if ([pb canReadObjectForClasses:@[[NSURL class]] options:@{ NSPasteboardURLReadingFileURLsOnlyKey: @YES }]) {
        return NSDragOperationCopy;
    }
    return NSDragOperationNone;
}

static BOOL bloodmac_perform_drag(id self, SEL _cmd, id<NSDraggingInfo> sender) {
    (void)self; (void)_cmd;
    NSPasteboard *pb = [sender draggingPasteboard];
    NSArray *urls = [pb readObjectsForClasses:@[[NSURL class]] options:@{ NSPasteboardURLReadingFileURLsOnlyKey: @YES }];
    if (urls.count == 0) return NO;
    NSURL *url = urls[0];
    if (!url.isFileURL || url.path == nil) return NO;
    const char *utf8 = [url.path UTF8String];
    if (utf8 == NULL) return NO;
    size_t len = strlen(utf8);
    if (len == 0 || len >= sizeof(g_drop_buf)) return NO;
    memcpy(g_drop_buf, utf8, len);
    g_drop_len = (uint32_t)len;
    g_drop_ready = YES;
    return YES;
}

static void bloodmac_install_drop(NSWindow *window) {
    if (g_drop_installed || window == nil || window.contentView == nil) return;
    NSView *cv = window.contentView;
    Class cls = [cv class];
    if (class_getInstanceMethod(cls, @selector(draggingEntered:)) == NULL) {
        class_addMethod(cls, @selector(draggingEntered:), (IMP)bloodmac_dragging_entered, "Q@:@");
    }
    if (class_getInstanceMethod(cls, @selector(performDragOperation:)) == NULL) {
        class_addMethod(cls, @selector(performDragOperation:), (IMP)bloodmac_perform_drag, "B@:@");
    }
    [cv registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
    g_drop_installed = YES;
}

uint64_t bloodmac_drop_poll(void) {
    if (!g_drop_ready) return 0;
    g_drop_ready = NO;
    return (uint64_t)g_drop_len;
}

uint64_t bloodmac_drop_byte(uint64_t index) {
    if (index < g_drop_len) return (uint64_t)g_drop_buf[index];
    return 0;
}

// ui.PointerCursor has no invisible variant. Balance our own hide only,
// including when the pointer leaves without sending a final move event.
void bloodmac_cursor(float left, float top, float width, float height) {
    static BOOL hidden;
    if (![NSThread isMainThread]) return;
    @autoreleasepool {
        NSWindow *window = NSApp.keyWindow;
        if (window != nil && !g_drop_installed) bloodmac_install_drop(window);
        BOOL inside = NO;
        if (isfinite(left) && isfinite(top) && isfinite(width) && isfinite(height) &&
            width > 0 && height > 0 && NSApp.active && window != nil &&
            window.contentView != nil && window.visible &&
            !window.miniaturized && !window.contentView.inLiveResize) {
            NSPoint screen = NSEvent.mouseLocation;
            NSPoint p = [window convertPointFromScreen:screen];
            CGFloat y = window.contentView.bounds.size.height - p.y;
            inside = p.x >= left && p.x < left + width && y >= top && y < top + height &&
                [NSWindow windowNumberAtPoint:screen belowWindowWithWindowNumber:0] == window.windowNumber;
        }
        if (inside == hidden) return;
        if (inside) [NSCursor hide];
        else [NSCursor unhide];
        hidden = inside;
    }
}
