// Exercise the native event path inside an offscreen text view. No global
// clipboard access, Accessibility permission, or events to other apps.
#import "../native/mac.m"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        NSString *draft = @"Hello from Cologne! 👩🏽‍💻\nSecond line: ä 🇩🇪 — #Test";
        assert(readText(board) == 0);
        assert([board setString:draft forType:NSPasteboardTypeString]);
        size_t count = readText(board);
        [board clearContents];
        [board releaseGlobally];
        NSMutableData *data = [NSMutableData dataWithLength:count];
        assert(bp_copy_bytes(data.mutableBytes, count));
        assert([data isEqualToData:[draft dataUsingEncoding:NSUTF8StringEncoding]]);

        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 640, 200)
                                                      styleMask:NSWindowStyleMaskTitled
                                                        backing:NSBackingStoreBuffered defer:NO];
        NSTextView *view = [[NSTextView alloc] initWithFrame:window.contentView.bounds];
        view.automaticSpellingCorrectionEnabled = NO;
        window.contentView = view;
        assert([window makeFirstResponder:view]);
        [draft enumerateSubstringsInRange:NSMakeRange(0, draft.length)
                                 options:NSStringEnumerationByComposedCharacterSequences
                              usingBlock:^(NSString *s, NSRange range, NSRange enclosing, BOOL *stop) {
            (void)range; (void)enclosing; (void)stop;
            UniChar text[s.length];
            [s getCharacters:text];
            bool lineBreak = [s isEqualToString:@"\n"];
            for (int down = 1; down >= 0; down--) {
                CGEventRef key = keyEvent(text, s.length, lineBreak, down);
                assert(key);
                NSEvent *event = [NSEvent eventWithCGEvent:key];
                assert(event.type == (down ? NSEventTypeKeyDown : NSEventTypeKeyUp));
                assert(!(event.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl)));
                assert((event.keyCode == kVK_Return) == lineBreak);
                if (lineBreak) assert(event.modifierFlags & NSEventModifierFlagShift);
                [window sendEvent:event];
                CFRelease(key);
            }
        }];
        assert([view.string isEqualToString:draft]);
        puts("OK: private pasteboard and offscreen macOS keyboard input");
    }
}
