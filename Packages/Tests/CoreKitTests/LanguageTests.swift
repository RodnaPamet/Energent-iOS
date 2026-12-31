import XCTest
@testable import CoreKit

final class LanguageTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "bg.energent.tests.language"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    func testTheAppIsBulgarianUntilThePersonChooses() {
        XCTAssertEqual(AppLanguage.chosen(in: defaults), .bg)
        // The key iOS keeps the phone's languages under is not read.
        defaults.set(["en-US"], forKey: "AppleLanguages")
        XCTAssertEqual(AppLanguage.chosen(in: defaults), .bg)
        AppLanguage.en.choose(in: defaults)
        XCTAssertEqual(AppLanguage.chosen(in: defaults), .en)
    }

    func testAChoiceThatCannotBeReadIsBulgarian() {
        defaults.set("de", forKey: AppLanguage.storageKey)
        XCTAssertEqual(AppLanguage.chosen(in: defaults), .bg)
    }

    func testTextsFollowTheChoiceAndNotThePhone() {
        XCTAssertEqual(CoreTexts.all.text("error.unknown", in: .bg), "Нещо се обърка. Опитайте отново.")
        XCTAssertEqual(CoreTexts.all.text("error.unknown", in: .en), "Something went wrong. Please try again.")
    }

    func testAKeyWithNoTextIsShownAsItselfAndNotAsAnEmptyLine() {
        XCTAssertEqual(CoreTexts.all.text("no.such.key", in: .en), "no.such.key")
    }

    func testEnglishKeepsBulgarianDatesAndMoney() {
        XCTAssertEqual(AppLanguage.en.locale.region?.identifier, "BG")
        XCTAssertEqual(AppLanguage.bg.locale.language.languageCode?.identifier, "bg")
    }
}
