#import <AppKit/AppKit.h>
#import <math.h>

// ui.PointerCursor has no invisible variant. Balance our own hide only,
// including when the pointer leaves without sending a final move event.
void bloodmac_cursor(float left, float top, float width, float height) {
    static BOOL hidden;
    if (![NSThread isMainThread]) return;
    @autoreleasepool {
        NSWindow *window = NSApp.keyWindow;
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
