import SwiftUI

/// Which list the Qur'an tab shows (surahs, juz or bookmarks), kept here so search can open
/// the tab on the one it found.
@MainActor @Observable final class QuranTabPage {
    static let shared = QuranTabPage()
    var page = QuranPage.surahs
}
