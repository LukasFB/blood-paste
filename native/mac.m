#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

static NSData *snapshot;

int32_t bpd_frontmost(void) {
    @autoreleasepool {
        // NSWorkspace updates its frontmost application on the main run loop.
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0, false);
        return NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier;
    }
}

static size_t readText(NSPasteboard *board) {
    NSString *text = [board stringForType:NSPasteboardTypeString];
    snapshot = [text dataUsingEncoding:NSUTF8StringEncoding];
    return snapshot.length;
}

size_t bpd_read_clipboard(void) {
    @autoreleasepool {
        return readText(NSPasteboard.generalPasteboard);
    }
}

bool bpd_copy_bytes(uint8_t *out, size_t count) {
    if (!snapshot || snapshot.length != count) return false;
    [snapshot getBytes:out length:count];
    snapshot = nil;
    return true;
}

// Match physical keys on the active layout when possible. Emoji and other
// characters without a single key use the event's Unicode text alone.
typedef struct { CGKeyCode code; bool shift; } Binding;

static Binding bindingFor(UniChar ch) {
    static UniChar layout[2][kVK_ANSI_Grave + 1];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        TISInputSourceRef source = TISCopyCurrentKeyboardLayoutInputSource();
        if (!source) return;
        CFDataRef data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData);
        if (data) {
            const UCKeyboardLayout *keys = (const UCKeyboardLayout *)CFDataGetBytePtr(data);
            for (int shift = 0; shift <= 1; shift++) {
                for (CGKeyCode code = 0; code <= kVK_ANSI_Grave; code++) {
                    UInt32 dead = 0;
                    UniChar value;
                    UniCharCount n = 0;
                    OSStatus status = UCKeyTranslate(keys, code, kUCKeyActionDown, shift ? shiftKey >> 8 : 0,
                                                     LMGetKbdType(), 0, &dead, 1, &n, &value);
                    if (status == noErr && !dead && n == 1 && value >= 32) layout[shift][code] = value;
                }
            }
        }
        CFRelease(source);
    });
    for (int shift = 0; shift <= 1; shift++) {
        for (CGKeyCode code = 0; code <= kVK_ANSI_Grave; code++) {
            if (layout[shift][code] == ch) return (Binding){code, shift};
        }
    }
    return (Binding){0};
}

static CGEventRef keyEvent(const UniChar *text, size_t length, bool lineBreak, bool down) {
    Binding key = {0};
    if (lineBreak) key = (Binding){kVK_Return, true};
    else if (length == 1 && text[0] >= 32) key = bindingFor(text[0]);
    CGEventRef event = CGEventCreateKeyboardEvent(NULL, key.code, down);
    if (!event) return NULL;
    CGEventSetFlags(event, key.shift ? kCGEventFlagMaskShift : 0);
    CGEventKeyboardSetUnicodeString(event, length, text);
    return event;
}

bool bpd_press(pid_t pid, const UniChar *text, size_t length, bool lineBreak) {
    CGEventRef down = keyEvent(text, length, lineBreak, true);
    CGEventRef up = keyEvent(text, length, lineBreak, false);
    bool ok = down && up;
    if (ok) {
        CGEventPostToPid(pid, down);
        CGEventPostToPid(pid, up);
    }
    if (down) CFRelease(down);
    if (up) CFRelease(up);
    return ok;
}

void bpd_alert(const char *title, size_t tn, const char *message, size_t mn) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        NSAlert *alert = [NSAlert new];
        alert.messageText = [[NSString alloc] initWithBytes:title length:tn encoding:NSUTF8StringEncoding];
        alert.informativeText = [[NSString alloc] initWithBytes:message length:mn encoding:NSUTF8StringEncoding];
        alert.alertStyle = NSAlertStyleWarning;
        [alert addButtonWithTitle:@"OK"];
        [NSApp activate];
        [alert runModal];
    }
}
