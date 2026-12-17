#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Run `block` and return the Objective-C exception it raised, or nil.
///
/// Swift cannot catch an `NSException`: one raised under a Swift frame ends
/// the process. AVAudioEngine raises them for conditions that are ordinary
/// at run time (the input device changed since the engine last looked), so
/// those calls go through here.
NSException *_Nullable YazCatchException(NS_NOESCAPE void (^block)(void));

NS_ASSUME_NONNULL_END
