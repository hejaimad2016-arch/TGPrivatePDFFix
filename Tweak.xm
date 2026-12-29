#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

// The controller is private Telegram implementation detail. This tweak is
// intentionally scoped to the App Store Telegram bundle by its filter plist.
// Declaring the expected superclass gives the compiler the UIViewController API.
@interface TGDocumentController : UIViewController
@end

static const void *kTGPrivatePDFInteractionKey = &kTGPrivatePDFInteractionKey;

%hook TGDocumentController

- (void)viewDidLoad {
    %orig;

    // Avoid presenting repeatedly if Telegram reloads this controller's view.
    if (objc_getAssociatedObject(self, kTGPrivatePDFInteractionKey) != nil) {
        return;
    }

    NSURL *documentURL = nil;
    @try {
        id candidate = [self valueForKey:@"_documentURL"];
        if ([candidate isKindOfClass:[NSURL class]]) {
            documentURL = (NSURL *)candidate;
        }
    } @catch (NSException *exception) {
        NSLog(@"[TGPrivatePDFFix] Could not read _documentURL: %@", exception);
        return;
    }

    if (documentURL == nil || ![[documentURL.pathExtension lowercaseString] isEqualToString:@"pdf"]) {
        return;
    }

    // This implementation supports local file URLs. A remote URL must first
    // be downloaded through Telegram's own document cache/API.
    if (![documentURL isFileURL]) {
        NSLog(@"[TGPrivatePDFFix] Document URL is not a local file URL: %@", documentURL);
        return;
    }

    NSFileManager *fileManager = [NSFileManager defaultManager];
    if (![fileManager fileExistsAtPath:documentURL.path]) {
        NSLog(@"[TGPrivatePDFFix] PDF does not exist at path: %@", documentURL.path);
        return;
    }

    NSString *documentsPath = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    if (documentsPath.length == 0) {
        return;
    }

    NSString *fileName = documentURL.lastPathComponent.length ? documentURL.lastPathComponent : @"TelegramDocument.pdf";
    NSString *destinationPath = [documentsPath stringByAppendingPathComponent:fileName];

    // Avoid overwriting a previously exported PDF with the same filename.
    if ([fileManager fileExistsAtPath:destinationPath]) {
        NSString *base = [fileName stringByDeletingPathExtension];
        NSString *extension = fileName.pathExtension.length ? fileName.pathExtension : @"pdf";
        NSUInteger index = 2;
        do {
            NSString *candidateName = [NSString stringWithFormat:@"%@-%lu.%@", base, (unsigned long)index, extension];
            destinationPath = [documentsPath stringByAppendingPathComponent:candidateName];
            index++;
        } while ([fileManager fileExistsAtPath:destinationPath]);
    }

    NSURL *destinationURL = [NSURL fileURLWithPath:destinationPath];
    NSError *copyError = nil;
    if (![fileManager copyItemAtURL:documentURL toURL:destinationURL error:&copyError]) {
        NSLog(@"[TGPrivatePDFFix] PDF copy failed: %@", copyError);
        return;
    }

    UIDocumentInteractionController *interactionController =
        [UIDocumentInteractionController interactionControllerWithURL:destinationURL];
    interactionController.UTI = @"com.adobe.pdf";

    // Retain the controller for the lifetime of the Telegram document view.
    objc_setAssociatedObject(self,
                             kTGPrivatePDFInteractionKey,
                             interactionController,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *anchorView = self.view;
        if (anchorView == nil || !anchorView.window) {
            NSLog(@"[TGPrivatePDFFix] Document view is not visible; export menu not presented.");
            return;
        }

        BOOL presented = [interactionController presentOpenInMenuFromRect:anchorView.bounds
                                                                   inView:anchorView
                                                                 animated:YES];
        if (!presented) {
            NSLog(@"[TGPrivatePDFFix] Could not present Open In menu.");
        }
    });
}

%end
