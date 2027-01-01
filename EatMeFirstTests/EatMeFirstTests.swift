import SwiftData
import SwiftUI
import XCTest
@testable import EatMeFirst

final class EatMeFirstTests: XCTestCase {
    private func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        var c = Calendar(identifier: .gregorian); c.timeZone = .current
        return c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }
    private func parse(_ s: String, dayFirst: Bool = true) -> ExpiryDateParser.Result? {
        ExpiryDateParser(now: day(2027, 1, 1), dayFirst: dayFirst).parse(s)
    }

    func testFormats() {
        let cases: [(String, Date)] = [
            ("BEST BEFORE 25/03/2027", day(2027, 3, 25)), ("EXP 2027-03-25", day(2027, 3, 25)),
            ("Use by 12 Mar 27", day(2027, 3, 12)), ("12MAR2027", day(2027, 3, 12)),
            ("March 12, 2027", day(2027, 3, 12)), ("BB 02/2028", day(2028, 2, 29)),
            ("EXP JUN 2027", day(2027, 6, 30)), ("USE BY 14 JAN", day(2027, 1, 14)),
            ("12 MAR 10:30", day(2027, 3, 12)), ("28 DEC", day(2026, 12, 28)),
            ("September 5 2027", day(2027, 9, 5))]
        for (text, expected) in cases { XCTAssertEqual(parse(text)?.date, expected, text) }
    }
    func testAmbiguousOrder() {
        XCTAssertEqual(parse("03/04/2027"), .init(date: day(2027, 4, 3), alternative: day(2027, 3, 4)))
        XCTAssertEqual(parse("03/04/2027", dayFirst: false), .init(date: day(2027, 3, 4), alternative: day(2027, 4, 3)))
    }
    func testLatestDateWins() {
        XCTAssertEqual(parse("MFG 01/12/2026\nEXP 20/06/2027")?.date, day(2027, 6, 20))
    }
    func testRejectsNonsense() {
        for s in ["", "LOT 48213", "$3.99", "31/02/2027", "MARGARINE 500g", "99/99/2027"] { XCTAssertNil(parse(s), s) }
    }
    func testUrgency() {
        XCTAssertEqual([-1, 0, 2, 3, 7, 8].map(Urgency.init(daysLeft:)), [.expired, .soon, .soon, .week, .week, .later])
    }
    func testReminders() {
        let plan = ReminderScheduler.plan(foods: [.init(name: "Milk", expiry: day(2027, 1, 3))], minutes: 540, now: day(2027, 1, 1, 12))
        XCTAssertEqual(plan.map(\.fireDate), [day(2027, 1, 2, 9), day(2027, 1, 3, 9)])
        XCTAssertEqual(plan.map(\.body), ["Tomorrow: Milk", "Today: Milk"])
    }
    @MainActor func testEatenAndUndo() throws {
        let container = try ModelContainer(for: FoodItem.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let milk = FoodItem(name: "Milk", emoji: "", expiryDate: .now, place: .fridge)
        container.mainContext.insert(milk)
        let finisher = FoodFinisher()
        finisher.finish(milk, as: .eaten)
        XCTAssertEqual(milk.status, .eaten)
        XCTAssertNotNil(milk.finishedDate)
        finisher.undo()
        XCTAssertEqual(milk.status, .active)
        XCTAssertNil(milk.finishedDate)
        XCTAssertNil(finisher.last)
    }
    func testKindGuess() {
        let cases: [(String, FoodKind)] = [("Strawberries", .healthy), ("Strawberry Ice Cream", .junk), ("Chocolate", .junk),
                                           ("Chicken Nuggets", .junk), ("Whole Milk", .everyday), ("", .everyday)]
        for (name, kind) in cases { XCTAssertEqual(FoodKind.guess(for: name), kind, name) }
    }
    @MainActor func testSorting() {
        let now = day(2027, 1, 1)
        func food(_ n: String, _ d: Int, _ added: Int) -> FoodItem {
            let f = FoodItem(name: n, emoji: "", expiryDate: day(2027, 1, d), place: .fridge); f.addedDate = day(2026, 12, added); return f
        }
        let foods = [food("Cake", 2, 1), food("Milk", 20, 3), food("Apple", 5, 2)]
        func names(_ s: FoodSort) -> [[String]] { s.groups(foods, now: now).map { $0.items.map(\.name) } }
        XCTAssertEqual(names(.date), [["Cake"], ["Apple"], ["Milk"]])
        XCTAssertEqual(names(.healthy), [["Apple"], ["Milk"], ["Cake"]])
        XCTAssertEqual(names(.junk), [["Cake"], ["Milk"], ["Apple"]])
        XCTAssertEqual(names(.name), [["Apple", "Cake", "Milk"]])
        XCTAssertEqual(names(.added), [["Milk", "Apple", "Cake"]])
        foods[0].kindRaw = "healthy"
        XCTAssertEqual(names(.healthy), [["Cake", "Apple"], ["Milk"]])
    }
    func testWidgetSkipsPastFood() {
        let foods = [5, 1, 3].map { SharedFood(name: "\($0)", emoji: "", expiry: day(2027, 1, $0)) }
        XCTAssertEqual(WidgetStore.upcoming(foods, now: day(2027, 1, 2, 9)).map(\.name), ["3", "5"])
    }
    /// Draws the widgets to a picture for checking by eye. Runs only when SNAP_DIR is set.
    @MainActor func testWidgetPictures() throws {
        guard let dir = ProcessInfo.processInfo.environment["SNAP_DIR"] else { throw XCTSkip("SNAP_DIR not set") }
        let now = day(2027, 1, 1)
        let foods = [("Whole Milk", "🥛", 1), ("Strawberries", "🍓", 2), ("Chicken Breast", "🍗", 3), ("Greek Yogurt", "🥣", 6)]
            .map { SharedFood(name: $0.0, emoji: $0.1, expiry: day(2027, 1, $0.2)) }
        func tile(_ v: some View, _ w: CGFloat, _ h: CGFloat) -> some View {
            v.padding(16).frame(width: w, height: h).background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
        }
        func board(_ scheme: ColorScheme) -> some View {
            VStack(spacing: 14) {
                HStack(spacing: 14) { tile(SmallFoodWidget(foods: foods, now: now), 160, 160); tile(SmallFoodWidget(foods: [], now: now), 160, 160) }
                tile(ListFoodWidget(foods: foods, now: now, limit: 3), 334, 160)
                HStack(spacing: 14) {
                    CircularFoodWidget(foods: foods, now: now).frame(width: 72, height: 72).clipShape(.circle)
                    RectangularFoodWidget(foods: foods, now: now).frame(width: 165, height: 72)
                }
            }
            .padding(20).background(Color(.systemGroupedBackground)).environment(\.colorScheme, scheme)
        }
        let renderer = ImageRenderer(content: HStack(spacing: 0) { board(.light); board(.dark) })
        renderer.scale = 2
        try XCTUnwrap(renderer.uiImage?.pngData()).write(to: URL(fileURLWithPath: dir + "/widgets.png"))
    }
    func testReadsDateFromImage() async throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 400)).image { c in
            UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 900, height: 400))
            ("BEST BEFORE\n25 MAR 2027" as NSString).draw(at: CGPoint(x: 60, y: 80), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 90)])
        }
        let text = try await TextRecognizer.text(in: image)
        XCTAssertEqual(parse(text)?.date, day(2027, 3, 25), text)
    }
}
