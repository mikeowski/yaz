import Foundation

/// The apps where learning from the user's fixes is blind: the text field
/// gives nothing back through Accessibility (terminals with their own
/// renderer, some agent apps). The menu says so the first time for each app,
/// not after every dictation.
struct UnreadableApps: Sendable, Equatable {
    private(set) var bundleIDs: Set<String> = []

    /// True the first time `bundleID` is reported, the time to tell the user.
    mutating func noteUnreadable(_ bundleID: String) -> Bool {
        bundleIDs.insert(bundleID).inserted
    }

    /// A field in the app was read after all (another field, a newer
    /// version): a later failure is news again.
    mutating func noteReadable(_ bundleID: String) {
        bundleIDs.remove(bundleID)
    }
}
