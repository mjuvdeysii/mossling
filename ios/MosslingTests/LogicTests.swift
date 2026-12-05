import XCTest
import SwiftUI
@testable import Mossling

final class LogicTests: XCTestCase {
    func testContentLoads() throws {
        let c = try Content.load()
        XCTAssertEqual(c.months.count, 37)
        XCTAssertEqual(c.activities.count, 46)
        XCTAssertNotNil(c.play("A11"))
        XCTAssertFalse(c.plays(of: 6).isEmpty)
        XCTAssertFalse(ArtIndex.shared.steps("A11").isEmpty)
    }

    func testEpochDayRoundTrip() {
        let d = Day(y: 2026, m: 4, d: 2)
        XCTAssertEqual(d.epochDay, 20545)   // java.time LocalDate.of(2026, 4, 2).toEpochDay()
        XCTAssertEqual(Day(epochDay: d.epochDay), d)
        XCTAssertEqual(Day(y: 1970, m: 1, d: 1).weekdayIndex, 3) // Thursday
        XCTAssertEqual(Day(y: 2026, m: 10, d: 22).monday, Day(y: 2026, m: 10, d: 19))
    }

    func testAgeCountsLikeTheContent() {
        let birth = Day(y: 2026, m: 4, d: 2)
        let a = Age.on(birth: birth, today: Day(y: 2026, m: 10, d: 19))
        XCTAssertEqual(a.months, 6); XCTAssertEqual(a.days, 17); XCTAssertEqual(a.toNext, 14); XCTAssertEqual(a.lived, 201)
        // born on the 31st: the month turns on the last day of a shorter month
        let b = Age.on(birth: Day(y: 2026, m: 1, d: 31), today: Day(y: 2026, m: 2, d: 28))
        XCTAssertEqual(b.months, 1); XCTAssertEqual(b.days, 0)
        XCTAssertEqual(Age.on(birth: birth, today: Day(y: 2029, m: 6, d: 1)).bookMonth, 36)
    }

    func testShelfFormatMatchesAndroid() throws {
        let c = try Content.load()
        let s = Shelf.format(Day(y: 2026, m: 10, d: 22), ["A11", "A08"])
        XCTAssertEqual(s, "\(Day(y: 2026, m: 10, d: 19).epochDay)|A11,A08")
        let cur = Shelf.current(c, 6, stored: s, today: Day(y: 2026, m: 10, d: 23))
        XCTAssertEqual(cur.plays.map(\.code), ["A11", "A08"]); XCTAssertFalse(cur.stale)
        XCTAssertTrue(Shelf.current(c, 6, stored: s, today: Day(y: 2026, m: 10, d: 27)).stale)
        XCTAssertEqual(Shelf.current(c, 6, stored: "", today: Day(y: 2026, m: 10, d: 23)).plays.count, 3)
    }

    func testGrowthMatchesWho() throws {
        let g = try Growth.load()
        // WHO girls weight-for-age, birth median 3.2322 kg; at 6 months median 7.2970 kg
        XCTAssertEqual(g.at(.weight, girl: true, months: 0, percentile: 50), 3.2322, accuracy: 0.01)
        XCTAssertEqual(g.at(.weight, girl: true, months: 6, percentile: 50), 7.297, accuracy: 0.02)
        XCTAssertEqual(g.percentile(.weight, girl: true, months: 6, value: g.at(.weight, girl: true, months: 6, percentile: 50)), 50, accuracy: 0.5)
        XCTAssertEqual(g.percentile(.weight, girl: true, months: 6, value: g.at(.weight, girl: true, months: 6, percentile: 97)), 97, accuracy: 0.5)
    }

    func testShapes() {
        XCTAssertFalse(Shapes.mossBody.isEmpty)
        let r = Shapes.mossBody.boundingRect
        XCTAssertEqual(r.minX, 14, accuracy: 2); XCTAssertEqual(r.maxX, 87.5, accuracy: 2)
        XCTAssertEqual(Shapes.mossTufts.boundingRect.minY, 41, accuracy: 3)
        XCTAssertFalse(Shapes.mintA.isEmpty)
    }

    // MARK: records — acceptance tests for the parents' feedback (midnight, pause, sides)

    private func t(_ d: Int, _ h: Int, _ mi: Int) -> Double {
        Day.cal.date(bySettingHour: h, minute: mi, second: 0, of: Day(y: 2026, m: 10, d: d).date)!.timeIntervalSince1970 * 1000
    }

    func testSleepAcrossMidnightCountsOnEachDay() {
        let s = LogEntry(type: LogType.sleep, start: t(18, 22, 0), end: t(19, 6, 30))
        XCTAssertEqual(s.seconds(on: Day(y: 2026, m: 10, d: 18)), 2 * 3600, accuracy: 1)
        XCTAssertEqual(s.seconds(on: Day(y: 2026, m: 10, d: 19)), 6.5 * 3600, accuracy: 1)
        XCTAssertEqual(s.seconds(on: Day(y: 2026, m: 10, d: 20)), 0)
        XCTAssertTrue(s.carriedOver(into: Day(y: 2026, m: 10, d: 19)))
        XCTAssertFalse(s.carriedOver(into: Day(y: 2026, m: 10, d: 18)))
    }

    func testPauseIsTakenOff() {
        // 20 minutes on the clock, 5 of them paused
        let e = LogEntry(type: LogType.nurse, start: t(19, 10, 0), end: t(19, 10, 20), side: "l", detail: "paused:300000")
        XCTAssertEqual(e.pausedSeconds, 300)
        XCTAssertEqual(e.activeSeconds, 900, accuracy: 0.5)
        XCTAssertEqual(e.seconds(on: Day(y: 2026, m: 10, d: 19)), 900, accuracy: 0.5)
        // a pause across midnight is shared out in proportion to each day's part
        let s = LogEntry(type: LogType.sleep, start: t(18, 23, 0), end: t(19, 1, 0), detail: "paused:1200000")
        XCTAssertEqual(s.seconds(on: Day(y: 2026, m: 10, d: 18)) + s.seconds(on: Day(y: 2026, m: 10, d: 19)), 100 * 60, accuracy: 1)
        // other text in detail is not a pause
        XCTAssertEqual(LogEntry(type: LogType.solid, start: 0, detail: "米粉").pausedSeconds, 0)
    }

    func testStoppingWhilePausedDoesNotTakeThePauseOffTwice() {
        var b = JournalFile.Body()
        // started 10:00, paused 10:05–10:07, paused again at 10:15, stopped at 10:20
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l", pausedAt: t(19, 10, 15), pausedTotal: 120_000)]
        let out = JournalFile.stopping(b, LogType.nurse, now: t(19, 10, 20))
        XCTAssertTrue(out.timers.isEmpty)
        let e = out.logs[0]
        XCTAssertEqual(e.end, t(19, 10, 15))
        XCTAssertEqual(e.activeSeconds, 13 * 60, accuracy: 0.5)    // 15 minutes less the 2-minute pause
    }

    func testSwitchingSidesKeepsEachSide() {
        var b = JournalFile.Body()
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l")]
        b = JournalFile.switchingSide(b, LogType.nurse, now: t(19, 10, 8))
        XCTAssertEqual(b.logs.count, 1)
        XCTAssertEqual(b.logs[0].side, "l"); XCTAssertEqual(b.logs[0].activeSeconds, 480, accuracy: 0.5)
        XCTAssertEqual(b.timers[0].side, "r"); XCTAssertEqual(b.timers[0].start, t(19, 10, 8))
        b = JournalFile.stopping(b, LogType.nurse, now: t(19, 10, 15))
        XCTAssertEqual(b.logs.count, 2)
        XCTAssertEqual(b.logs[1].side, "r"); XCTAssertEqual(b.logs[1].activeSeconds, 420, accuracy: 0.5)
        // one feed, both sides, as the timer screen shows them
        XCTAssertEqual(b.logs.feedCount(), 1)
        let sides = b.logs.feedSides(before: b.logs[1].end!)
        XCTAssertEqual(sides["l"] ?? 0, 480, accuracy: 0.5)
        XCTAssertEqual(sides["r"] ?? 0, 420, accuracy: 0.5)
        // a feed two hours later is a second feed; a bottle is a feed of its own
        let more = b.logs + [LogEntry(type: LogType.nurse, start: t(19, 12, 15), end: t(19, 12, 30), side: "l"), LogEntry(type: LogType.bottle, start: t(19, 15, 0), amount: 90)]
        XCTAssertEqual(more.feedCount(), 3)
    }

    func testATapOnTheOtherSideRightAwayIsNotAnEntry() {
        var b = JournalFile.Body()
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l")]
        b = JournalFile.switchingSide(b, LogType.nurse, now: t(19, 10, 0) + 10_000)
        XCTAssertTrue(b.logs.isEmpty)
        XCTAssertEqual(b.timers[0].side, "r"); XCTAssertEqual(b.timers[0].start, t(19, 10, 0))
    }

    @MainActor func testSideEntriesExportInTheAndroidFormat() throws {
        // the entries a side change writes go out through the shared record file with only Android's fields
        var b = JournalFile.Body()
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l", pausedTotal: 60_000)]
        b = JournalFile.switchingSide(b, LogType.nurse, now: t(19, 10, 8))
        let app = AppModel(defaults: UserDefaults(suiteName: "export-\(UUID().uuidString)")!)
        app.consent = Consent.version   // a guardian who agreed: ticks are kept only with consent
        let root = try JSONSerialization.jsonObject(with: RecordFile.json(app, b)) as! [String: Any]
        let logs = (root["mossling"] as! [String: Any])["logs"] as! [[String: Any]]
        XCTAssertEqual(logs.count, 1)
        XCTAssertTrue(Set(logs[0].keys).isSubset(of: ["type", "start", "end", "amount", "side", "detail"]), "\(logs[0].keys)")
        XCTAssertEqual(logs[0]["side"] as? String, "l")
        XCTAssertEqual(logs[0]["detail"] as? String, "paused:60000")
        XCTAssertEqual((logs[0]["end"] as? NSNumber)?.int64Value, Int64(t(19, 10, 8)))
    }

    func testAFeedAcrossMidnightCountsOnTheDayItBegan() {
        let logs = [LogEntry(type: LogType.nurse, start: t(18, 23, 55), end: t(19, 0, 5), side: "l"),
                    LogEntry(type: LogType.nurse, start: t(19, 0, 5), end: t(19, 0, 12), side: "r")]
        XCTAssertEqual(logs.feedCount(from: Day(y: 2026, m: 10, d: 19).date.timeIntervalSince1970 * 1000), 0)
        XCTAssertEqual(logs.feedCount(from: Day(y: 2026, m: 10, d: 18).date.timeIntervalSince1970 * 1000), 1)
    }

    func testReleaseRequirementsAreInTheBundle() {
        // App Store: a privacy manifest in the app; the legal documents shown in the app; export compliance declared
        XCTAssertNotNil(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"), "PrivacyInfo.xcprivacy is not in the app bundle")
        for d in ["PRIVACY", "TERMS", "DISCLAIMER"] { XCTAssertNotNil(Bundle.main.url(forResource: d, withExtension: "md"), d) }
        if let privURL = Bundle.main.url(forResource: "PRIVACY", withExtension: "md"),
           let privText = try? String(contentsOf: privURL, encoding: .utf8) {
            XCTAssertTrue(privText.contains("我的 › 数据与离线备份"))
            XCTAssertFalse(privText.contains("工坊 ›"))
        }
        if let privEnURL = Bundle.main.url(forResource: "PRIVACY_EN", withExtension: "md"),
           let privEnText = try? String(contentsOf: privEnURL, encoding: .utf8) {
            XCTAssertTrue(privEnText.contains("Me › Data & Local Backup"))
            XCTAssertFalse(privEnText.contains("Studio ›"))
        }
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption") as? Bool, false)
        XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription"))
    }

    func testEveryPlayHasItsTrayAndEveryAreaItsSticker() {
        let c = try! Content.load()
        for p in c.activities { XCTAssertNotNil(ArtIndex.shared.size["tray_\(p.code.lowercased()).webp"], p.code) }
        for k in ["A", "B", "C", "D", "E", "F"] { XCTAssertNotNil(IconTile.sticker(Palette.areaSymbol(k)), k) }
        for t in LogType.buttons { XCTAssertNotNil(IconTile.sticker(LogType.symbol(t)), t) }
    }

    func testChangingSidesNeverLooksLikeAReset() {
        // reported: changing sides from the widget set the clock back to 0:00 — every clock must show the whole feed
        var b = JournalFile.Body()
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l", pausedTotal: 60_000)]
        let before = b.timers[0].total(t(19, 10, 8))                      // 8 min less a 1-min pause = 7 min
        b = JournalFile.switchingSide(b, LogType.nurse, now: t(19, 10, 8))
        let after = b.timers[0].total(t(19, 10, 8))
        XCTAssertEqual(before, 420, accuracy: 0.5)
        XCTAssertEqual(after, before, accuracy: 0.5, "the clock jumped when the side changed")
        XCTAssertEqual(b.timers[0].total(t(19, 10, 10)), 540, accuracy: 0.5)   // and keeps counting the whole feed
        XCTAssertEqual(b.timers[0].elapsed(t(19, 10, 10)), 120, accuracy: 0.5) // while the side counts from its change
        // a Live Activity counting up from countsFrom shows the same total
        XCTAssertEqual(Date(timeIntervalSince1970: t(19, 10, 10) / 1000).timeIntervalSince(b.timers[0].countsFrom), 540, accuracy: 0.5)
        // a file written before `carried` existed still reads
        let old = #"{"type":"nurse","start":1000,"side":"l","pausedTotal":0}"#.data(using: .utf8)!
        XCTAssertEqual(try JSONDecoder().decode(RunningTimer.self, from: old).carried, 0)
    }

    /// The bead chain: every month has its own place, a touch on a bead picks that bead, and the years wind (the end of
    /// one year sits right above the start of the next).
    func testShortPhrasesNeverBreak() {
        let u = unbroken("共 8 小时 30 分")
        XCTAssertFalse(u.contains(" "))
        XCTAssertEqual(u.replacingOccurrences(of: "\u{2060}", with: "").replacingOccurrences(of: "\u{00A0}", with: " "), "共 8 小时 30 分")
        let long = String(repeating: "很长的备注", count: 5)
        XCTAssertEqual(unbroken(long), long)
    }

    func testTheGrowthPathWinds() {
        let w: CGFloat = 329
        var seen = Set<String>()
        for m in 0...36 {
            let p = MapGeo.point(m, width: w)
            XCTAssertTrue(seen.insert("\(Int(p.x))-\(Int(p.y))").inserted, "two months share a place")
            XCTAssertEqual(MapGeo.month(near: p, width: w), m)
            XCTAssertEqual(MapGeo.month(near: CGPoint(x: p.x + 4, y: p.y - 6), width: w), m, "a touch a little off still picks it")
            XCTAssertTrue(p.x >= 0 && p.x <= w)
        }
        XCTAssertEqual(MapGeo.point(12, width: w).x, MapGeo.point(13, width: w).x, accuracy: 0.01)
        XCTAssertEqual(MapGeo.point(24, width: w).x, MapGeo.point(25, width: w).x, accuracy: 0.01)
        // growing up is walking on up the hills: birth at the foot, three years at the top
        XCTAssertGreaterThan(MapGeo.point(0, width: w).y, MapGeo.point(36, width: w).y)
        // Moss (up to 66 points) stands on any stone without leaving the map
        for m in 0...36 { XCTAssertGreaterThanOrEqual(MapGeo.point(m, width: w).y - 66, 0) }
    }

    /// Night mode is where contrast breaks first (a bright fill under white text, a dark ink on the lamp page), so
    /// every colour role is checked against every surface it is drawn on, in both appearances (WCAG 2.2: 4.5:1 for
    /// text, 3:1 for large or bold text and controls).
    func testEveryColourRoleReadsByDayAndAtNight() {
        func lum(_ c: Color, _ scheme: ColorScheme) -> Double {
            var env = EnvironmentValues(); env.colorScheme = scheme
            let r = c.resolve(in: env)   // linear components
            return 0.2126 * Double(r.linearRed) + 0.7152 * Double(r.linearGreen) + 0.0722 * Double(r.linearBlue)
        }
        func ratio(_ a: Color, _ b: Color, _ s: ColorScheme) -> Double {
            let x = lum(a, s), y = lum(b, s); return (max(x, y) + 0.05) / (min(x, y) + 0.05)
        }
        let crayons: [(String, Color)] = [("teal", Crayon.teal), ("pink", Crayon.pink), ("sunflower", Crayon.sunflower), ("cherry", Crayon.cherry),
                                          ("sky", Crayon.sky), ("tangerine", Crayon.tangerine), ("lilac", Crayon.lilac), ("peach", Crayon.peach)]
        let paper = Color(hex: 0xFBF7F0), white = Color.white
        let darkSurfaces: [(String, Color)] = [("dark page", Palette.background), ("lamp page", Palette.lampPage), ("lamp card", Palette.lampCard), ("grouped cell", Color(hex: 0x2C2C2E)),
                                               ("dark card", Palette.card), ("dark fill", Palette.fill)]
        for (n, c) in crayons {
            XCTAssertGreaterThanOrEqual(ratio(Crayon.ink(c), paper, .light), 4.5, "\(n) ink on paper")
            XCTAssertGreaterThanOrEqual(ratio(Crayon.ink(c), white, .light), 4.5, "\(n) ink on a white card")
            for (sn, s) in darkSurfaces { XCTAssertGreaterThanOrEqual(ratio(Crayon.ink(c), s, .dark), 4.5, "\(n) ink on the \(sn)") }
            for scheme in [ColorScheme.light, .dark] {
                XCTAssertGreaterThanOrEqual(ratio(Crayon.buttonFill(c), white, scheme), 4.5, "white text on \(n) button fill")
                XCTAssertGreaterThanOrEqual(ratio(Crayon.fill(c, true), white, scheme), 4.5, "white text on \(n) fill under the lamp")
            }
        }
        for (sn, s) in darkSurfaces.dropFirst() { XCTAssertGreaterThanOrEqual(ratio(Palette.lampTint, s, .dark), 4.5, "lamp tint on the \(sn)") }
        XCTAssertGreaterThanOrEqual(ratio(Palette.lampTint, white, .dark), 3, "white on the lamp tint (selected day, prominent button)")
        XCTAssertGreaterThanOrEqual(ratio(Palette.accent, paper, .light), 4.5)
        // secondary text on paper, a white card, the fill, and the faintly tinted cards (lilac, peach, sunflower washes)
        for (sn, s) in [("paper", paper), ("white", white), ("fill", Color(hex: 0xF2EBE0)), ("lilac card", Color(hex: 0xF1ECF8)), ("peach card", Color(hex: 0xFCEBDD))] {
            XCTAssertGreaterThanOrEqual(ratio(Palette.secondaryText, s, .light), 4.5, "secondary text on \(sn)")
        }
        for (sn, s) in darkSurfaces.dropFirst() { XCTAssertGreaterThanOrEqual(ratio(Palette.secondaryText, s, .dark), 4.5, "secondary text on the \(sn)") }
        XCTAssertGreaterThanOrEqual(ratio(Palette.accent, Palette.background, .dark), 4.5)
        XCTAssertGreaterThanOrEqual(ratio(Palette.accentFill, white, .dark), 4.5)
    }

    func testOneTapOnASidePausesOrChangesSides() {
        // the feeding screen has one gesture: tap the side being fed to pause or go on, tap the other side to change
        var b = JournalFile.Body()
        b.timers = [RunningTimer(type: LogType.nurse, start: t(19, 10, 0), side: "l")]
        b = JournalFile.tappingSide(b, LogType.nurse, "l", now: t(19, 10, 5))          // pause on the left
        XCTAssertEqual(b.timers[0].pausedAt, t(19, 10, 5))
        b = JournalFile.tappingSide(b, LogType.nurse, "l", now: t(19, 10, 7))          // go on
        XCTAssertNil(b.timers[0].pausedAt)
        XCTAssertEqual(b.timers[0].paused(t(19, 10, 7)), 120, accuracy: 0.5)
        b = JournalFile.tappingSide(b, LogType.nurse, "l", now: t(19, 10, 9))          // pause again …
        b = JournalFile.tappingSide(b, LogType.nurse, "r", now: t(19, 10, 10))         // … and change sides while paused
        XCTAssertNil(b.timers[0].pausedAt, "changing sides runs the clock")
        XCTAssertEqual(b.timers[0].side, "r")
        XCTAssertEqual(b.logs.count, 1); XCTAssertEqual(b.logs[0].activeSeconds, 7 * 60, accuracy: 0.5)
        // the whole feed: 7 min fed, 3 min of pauses, and both carried over to the right side
        XCTAssertEqual(b.timers[0].total(t(19, 10, 10)), 420, accuracy: 0.5)
        XCTAssertEqual(b.timers[0].paused(t(19, 10, 10)), 180, accuracy: 0.5)
        // a quick tap back while paused within 30 s just changes the side, running
        b = JournalFile.tappingSide(b, LogType.nurse, "r", now: t(19, 10, 10) + 5_000)
        b = JournalFile.tappingSide(b, LogType.nurse, "l", now: t(19, 10, 10) + 15_000)
        XCTAssertEqual(b.timers[0].side, "l"); XCTAssertNil(b.timers[0].pausedAt); XCTAssertEqual(b.logs.count, 1)
    }

    func testTheShelfCountsOneWeekOneWay() {
        let monday = Date(timeIntervalSince1970: 1_760_918_400)   // a Monday 00:00 UTC
        let times = [monday.addingTimeInterval(-60), monday, monday.addingTimeInterval(3_600 * 30)]
        XCTAssertEqual(Shelf.week(times, since: monday), 2, "last Sunday does not count; Monday at midnight does")
        XCTAssertEqual(Shelf.week([], since: monday), 0)
        // 先玩这件: fewest this week, then fewest in all, then shelf order
        let week = ["A": 1, "B": 0, "C": 0], total = ["A": 1, "B": 5, "C": 2]
        XCTAssertEqual(Shelf.first(["A", "B", "C"], week: { week[$0]! }, total: { total[$0]! }), "C")
        XCTAssertEqual(Shelf.first(["A", "B"], week: { _ in 0 }, total: { _ in 0 }), "A")
        XCTAssertNil(Shelf.first([], week: { _ in 0 }, total: { _ in 0 }))
    }

    func testHowLongAgoIsSaidOneWay() {
        let now = Date(timeIntervalSince1970: 1_760_990_000)
        XCTAssertEqual(ago(now.addingTimeInterval(-30), now: now), L10n.t("刚刚", "just now"))
        XCTAssertEqual(ago(now.addingTimeInterval(-25 * 60), now: now), L10n.t("25 分前", "25 min ago"))
        XCTAssertEqual(ago(now.addingTimeInterval(-(3 * 60 + 20) * 60), now: now), L10n.t("3 小时前", "3 hr ago"))
        XCTAssertEqual(ago(now.addingTimeInterval(-23 * 3600), now: now), L10n.t("23 小时前", "23 hr ago"), "earlier today is never 天前")
        XCTAssertEqual(ago(now.addingTimeInterval(-50 * 3600), now: now), L10n.t("2 天前", "2 days ago"))
        // the last-time sentence names what was done, the same on the stage, the timer and the night card
        let logs = [LogEntry(type: LogType.diaper, start: (now.timeIntervalSince1970 - 600) * 1000, detail: "wet")]
        XCTAssertEqual(LastLine.phrase(LogType.diaper, in: logs, now: now), L10n.t("上次换尿布 10 分前", "Last change 10 min ago"))
        XCTAssertNil(LastLine.phrase(LogType.sleep, in: logs, now: now))
    }

    func testOneFeedIsDefinedOnce() {
        // 16:10–16:28 left, 16:28–16:40 right: one feed, begun at 16:10, one row on the time line
        let l = LogEntry(type: LogType.nurse, start: t(19, 16, 10), end: t(19, 16, 28), side: "l")
        let r = LogEntry(type: LogType.nurse, start: t(19, 16, 28), end: t(19, 16, 40), side: "r")
        let bottle = LogEntry(type: LogType.bottle, start: t(19, 19, 40), amount: 120)
        let nursed = LogEntry(type: LogType.nurse, start: t(19, 19, 41), end: t(19, 19, 50), side: "l")
        let nappy = LogEntry(type: LogType.diaper, start: t(19, 18, 5), detail: "wet")
        let logs = [r, nappy, l, bottle, nursed]
        let feeds = logs.feeds()
        XCTAssertEqual(feeds.count, 3, "a breast feed a minute after a bottle is a feed of its own")
        XCTAssertEqual(feeds[0].start, t(19, 16, 10))
        XCTAssertEqual(feeds[0].sides.map(\.side), ["l", "r"])
        XCTAssertEqual(feeds[0].sides[0].seconds, 18 * 60, accuracy: 0.5)
        XCTAssertEqual(feeds[0].sides[1].seconds, 12 * 60, accuracy: 0.5)
        XCTAssertEqual(logs.feedCount(), 3)
        XCTAssertEqual(logs.rows().count, 4, "five entries, four rows: the two sides are one row")
        XCTAssertEqual(logs.rows().filter { $0.count == 2 }.first?.map(\.id), [l.id, r.id])
        // the last breast feed began with its first side, and says its sides in order
        let early = [l, r]
        XCTAssertEqual(LastFact.of(LogType.nurse, in: early)?.at, l.startDate)
        XCTAssertEqual(LastFact.of(LogType.nurse, in: early)?.note, L10n.t("亲喂 · 左侧 → 右侧", "Nursing · Left → Right"))
        XCTAssertEqual(early.feedSides(before: t(19, 16, 41))["r"] ?? 0, 12 * 60, accuracy: 0.5)
        XCTAssertEqual(ago(Date(timeIntervalSince1970: t(19, 16, 10) / 1000), now: Date(timeIntervalSince1970: t(19, 18, 40) / 1000), precise: true), L10n.t("2 小时 30 分前", "2 hr 30 min ago"))
    }

    func testTheWeekTurnsByItselfAndSpreadsItsAreas() throws {
        let c = try Content.load()
        // three plays from three areas: 6 months is not two of a kind; at 0 months 趴卧 (N04) is among them
        let six = Shelf.suggest(c, 6, last: [])
        XCTAssertEqual(six, ["A11", "A09", "A15"])
        XCTAssertEqual(Set(six.compactMap { c.play($0) }.map { Palette.areaKey(of: $0) }).count, 3)
        XCTAssertTrue(Shelf.suggest(c, 0, last: []).contains("N04"))
        // not yet played comes before played
        XCTAssertFalse(Shelf.suggest(c, 6, last: [], played: { $0 == "A11" ? 2 : 0 }).first == "A11")
        // a new week: none of last week's, the stored form unchanged
        let mon = Day(y: 2026, m: 10, d: 19), next = Day(y: 2026, m: 10, d: 27)
        let stored = Shelf.format(mon, six)
        XCTAssertNil(Shelf.roll(c, 6, stored: stored, today: Day(y: 2026, m: 10, d: 22)), "the same week stands")
        let rolled = try XCTUnwrap(Shelf.roll(c, 6, stored: stored, today: next))
        let st = try XCTUnwrap(Shelf.parse(rolled))
        XCTAssertEqual(st.week, next.monday)
        XCTAssertTrue(Set(st.codes).isDisjoint(with: six))
        XCTAssertTrue(rolled.hasPrefix("\(next.monday.epochDay)|"))
        // the child turns 13 months mid-week: A11 (6–12 months) is replaced, the rest stays
        let outgrown = try XCTUnwrap(Shelf.roll(c, 13, stored: Shelf.format(mon, ["A11", "A15"]), today: Day(y: 2026, m: 10, d: 21)))
        let codes = try XCTUnwrap(Shelf.parse(outgrown)).codes
        XCTAssertFalse(codes.contains("A11")); XCTAssertTrue(codes.contains("A15")); XCTAssertEqual(codes.count, 3)
    }

    func testTodaysPickLastsTheDay() {
        let d = Day(y: 2026, m: 10, d: 21)
        let s = Shelf.formatPick("A09", today: d)
        XCTAssertEqual(Shelf.pick(s, today: d), "A09")
        XCTAssertNil(Shelf.pick(s, today: d.plus(days: 1)))
        XCTAssertNil(Shelf.pick("6:1", today: d), "the old form is ignored")
    }

    func testTodaysPlayStaysTodaysOncePlayed() {
        let d = UserDefaults(suiteName: "today-\(UUID().uuidString)")!
        let m = AppModel(defaults: d)
        m.consent = Consent.version   // a guardian who agreed: ticks are kept only with consent
        m.today = Day(y: 2026, m: 10, d: 21)
        m.birth = Day(y: 2026, m: 4, d: 2)
        m.setShelf(["A11", "A09", "A15"])
        let at = { (day: Day, h: Double) in LogEntry(type: LogType.play, start: (day.date.timeIntervalSince1970 + h * 3600) * 1000, detail: "A11 双手物品传递机会") }
        // A11 played on Monday: today's is the least played this week before today — A09
        let monday = JournalStore(preview: { var b = JournalFile.Body(); b.logs = [at(Day(y: 2026, m: 10, d: 19), 10)]; return b }())
        XCTAssertEqual(m.todayPlay(6, monday)?.code, "A09")
        // A09 played this morning: it is still today's (it does not jump to the next one)
        var b = JournalFile.Body()
        b.logs = [LogEntry(type: LogType.play, start: (m.today.date.timeIntervalSince1970 + 9 * 3600) * 1000, detail: "A09 安全镜面表情互动"), at(Day(y: 2026, m: 10, d: 19), 10)]
        XCTAssertEqual(m.todayPlay(6, JournalStore(preview: b))?.code, "A09")
        // 换一个 moves on, and holds for the day
        m.anotherToday(6, JournalStore(preview: b))
        XCTAssertEqual(m.todayPlay(6, JournalStore(preview: b))?.code, "A15")
        // a play chosen from another month is today's, even with a full week; the week is not cut
        m.setShelf(["A11", "A09", "A15", "A08"])
        m.playToday(m.content.play("N04")!, 6)
        XCTAssertEqual(m.todayPlay(6, JournalStore(preview: b))?.code, "N04")
        XCTAssertEqual(m.weekShelf(6).plays.count, 4)
    }

    func testAPlayIsCountedFromTheRecordsOnly() {
        let d = UserDefaults(suiteName: "played-\(UUID().uuidString)")!
        let m = AppModel(defaults: d)
        m.consent = Consent.version   // a guardian who agreed: ticks are kept only with consent
        m.today = Day(y: 2026, m: 10, d: 21)
        m.birth = Day(y: 2026, m: 4, d: 2)
        let in6 = (Day(y: 2026, m: 10, d: 10).date.timeIntervalSince1970 + 3600) * 1000
        let j = JournalStore(preview: { var b = JournalFile.Body(); b.logs = [LogEntry(type: LogType.play, start: in6, detail: "A09 安全镜面表情互动")]; return b }())
        XCTAssertEqual(m.played(in: 6, j), ["A09"])
        XCTAssertEqual(m.played(in: 5, j), [], "a play counts in the child's month of its date")
        // an entry taken back leaves nothing behind: no mark keeps it counted
        let none = JournalStore(preview: JournalFile.Body())
        XCTAssertEqual(m.played(in: 6, none), [])
        XCTAssertEqual(m.record(m.content.play("A09")!, none).count, 0)
        // a mark from before plays were dated still counts, for a play with no entries
        m.toggle(6, TickKind.did, "A11", "双手物品传递机会")
        XCTAssertEqual(m.played(in: 6, j), ["A09", "A11"])
    }

    func testDidPlayWritesOnlyTheRecordsAndUndoLeavesNothing() throws {
        JournalFile.beginTest(); defer { JournalFile.endTest() }
        let m = AppModel(defaults: UserDefaults(suiteName: "didplay-\(UUID().uuidString)")!)
        m.consent = Consent.version   // a guardian who agreed: ticks are kept only with consent
        m.birth = Day(y: 2026, m: 4, d: 2)
        let j = JournalStore(preview: JournalFile.Body())
        let p = try XCTUnwrap(m.content.play("A09"))
        XCTAssertTrue(m.didPlay(p, month: 6, j))
        XCTAssertEqual(j.plays("A09").count, 1)
        XCTAssertFalse(m.ticks.values.contains { $0.kind == TickKind.did }, "a play is an entry in the records, no mark beside it")
        let t = try XCTUnwrap(j.toast)
        j.undo(t)
        XCTAssertEqual(m.record(p, j).count, 0)
        XCTAssertTrue((0...36).allSatisfy { m.played(in: $0, j).isEmpty })
    }

    func testTwoSidesAreChangedTogetherOrNotAtAll() throws {
        JournalFile.beginTest(); defer { JournalFile.endTest() }
        let l = LogEntry(type: LogType.nurse, start: t(19, 16, 10), end: t(19, 16, 28), side: "l")
        let r = LogEntry(type: LogType.nurse, start: t(19, 16, 28), end: t(19, 16, 40), side: "r")
        var b = JournalFile.Body(); b.logs = [l, r]
        JournalFile.write(b)
        let j = JournalStore(preview: b)
        var l2 = l, r2 = r
        l2.end = t(19, 16, 25); r2.start = t(19, 16, 26)
        JournalFile.failWrites = true
        XCTAssertFalse(j.update([l2, r2]))
        XCTAssertEqual(JournalFile.read().logs.first { $0.id == l.id }?.end, l.end, "nothing half-written")
        JournalFile.failWrites = false
        XCTAssertTrue(j.update([l2, r2]))
        XCTAssertEqual(JournalFile.read().logs.first { $0.id == r.id }?.start, t(19, 16, 26))
        XCTAssertNotNil(j.toast?.restore, "one 撤销 for the change")
    }

    func testANewBirthDateChoosesTheWeekAnew() throws {
        let c = try Content.load()
        let d = Day(y: 2026, m: 10, d: 21)
        let old = Shelf.format(d, ["A11", "A09", "A15"])           // a 6-month week
        let next = try XCTUnwrap(Shelf.roll(c, 2, stored: old, today: d, fresh: true))
        let plays = try XCTUnwrap(Shelf.parse(next)).codes.compactMap { c.play($0) }
        XCTAssertFalse(plays.isEmpty)
        XCTAssertTrue(plays.allSatisfy { $0.from <= 2 && 2 <= $0.to }, "nothing the child has not reached yet")
        // a week that suits the month (one brought by a record file) stays as it is
        XCTAssertNil(Shelf.roll(c, 6, stored: old, today: d, fresh: true))
    }

    func testANewBirthDateKeepsWhatSuitsAndTurnsAnOldWeek() throws {
        let c = try Content.load()
        let d = Day(y: 2026, m: 10, d: 21)
        // A15 (6–18) suits 13 months; A11 (6–12) and A09 (4–12) do not: A15 stays, two others join it
        let mixed = try XCTUnwrap(Shelf.roll(c, 13, stored: Shelf.format(d, ["A11", "A09", "A15"]), today: d, fresh: true))
        let codes = try XCTUnwrap(Shelf.parse(mixed)).codes
        XCTAssertTrue(codes.contains("A15")); XCTAssertEqual(codes.count, 3)
        XCTAssertTrue(codes.compactMap { c.play($0) }.allSatisfy { $0.from <= 13 && 13 <= $0.to })
        // a week that suits but is last week's turns into this week's
        let last = Shelf.format(d.plus(days: -7), ["A11", "A09", "A15"])
        let turned = try XCTUnwrap(Shelf.roll(c, 6, stored: last, today: d, fresh: true))
        XCTAssertEqual(Shelf.parse(turned)?.week, d.monday)
    }

    func testDurationsKeepTheirUnits() {
        let s = labeled("距上一顿", "3 小时 30 分")
        // the only ordinary space is between the two pairs
        XCTAssertEqual(s.filter { $0 == " " }.count, 1)
        XCTAssertTrue(s.contains("\u{2060}"))
        XCTAssertEqual(s.replacingOccurrences(of: "\u{2060}", with: "").replacingOccurrences(of: "\u{00A0}", with: " "), "距上一顿 3 小时 30 分")
    }

    func testAFailedUndoSaysSo() throws {
        JournalFile.beginTest(); defer { JournalFile.endTest() }
        let j = JournalStore(preview: JournalFile.Body())
        XCTAssertTrue(j.record(LogEntry(type: LogType.diaper, start: 1_760_000_000_000, detail: "wet")))
        let t = try XCTUnwrap(j.toast)
        JournalFile.failWrites = true
        j.undo(t)
        XCTAssertEqual(j.toast?.failed, true)
        XCTAssertFalse(j.toast?.text.contains("已撤销") ?? true)
        XCTAssertEqual(j.logs.count, 1, "the entry is still there, as the file says")
        // a measurement that cannot be saved says false (the sheet stays open)
        XCTAssertFalse(j.saveMeasure(Measure(at: 1_760_000_000_000, weightG: 7400, lengthMm: nil, headMm: nil)))
    }

    func testATickIsKeptOnlyWithConsentAndCanAlwaysBeTakenOff() {
        let m = AppModel(defaults: UserDefaults(suiteName: "tick-\(UUID().uuidString)")!)
        m.consent = "declined"
        m.toggle(2, TickKind.vaccine, "0", "百白破疫苗第1剂")
        XCTAssertTrue(m.ticks.isEmpty, "declined: a vaccine given is the child's health information and is not kept")
        XCTAssertTrue(m.askConsent, "the consent card is offered again instead")
        m.consent = Consent.version; m.askConsent = false
        m.toggle(2, TickKind.vaccine, "0", "百白破疫苗第1剂")
        XCTAssertEqual(m.ticks.count, 1)
        m.consent = "declined"
        m.toggle(2, TickKind.vaccine, "0", "百白破疫苗第1剂")
        XCTAssertTrue(m.ticks.isEmpty, "taking a tick off needs no consent")
    }

    func testClearingRemovesTheChildAndTheExports() throws {
        JournalFile.beginTest(); defer { JournalFile.endTest() }
        let m = AppModel(defaults: UserDefaults(suiteName: "clear-\(UUID().uuidString)")!)
        m.consent = Consent.version
        m.birth = Day(y: 2026, m: 4, d: 2); m.nickname = "小满"
        m.toggle(2, TickKind.vaccine, "0", "百白破疫苗第1剂")
        let dir = DataView.exportFolder
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: dir.appendingPathComponent("test-export.md"))
        m.clearAll()
        XCTAssertNil(m.birth); XCTAssertEqual(m.nickname, ""); XCTAssertTrue(m.ticks.isEmpty); XCTAssertEqual(m.consent, "")
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.path), "exports in the Files app hold the child's records: cleared too")
    }

    func testV2ComplianceRegionalAndPretermBasics() throws {
        // Brand & Consent version
        XCTAssertEqual(Owner.email, "support@mostoworks.com")
        XCTAssertEqual(Owner.contactURL?.absoluteString, "mailto:support@mostoworks.com")
        XCTAssertTrue(Owner.contact.contains("[support@mostoworks.com](mailto:support@mostoworks.com)"))
        XCTAssertTrue(Owner.fill("Contact: {{CONTACT}}").contains("mailto:support@mostoworks.com"))
        XCTAssertEqual(Consent.version, "2026-11-27")
        XCTAssertEqual(HandoverWebCodec.defaultOrigin, "https://mostoworks.com/")

        // 4-region schedules & screening cues
        XCTAssertEqual(HealthRegion.allCases.count, 4)
        XCTAssertFalse(HealthRegion.schedule(for: .us, month: 2).isEmpty)
        XCTAssertFalse(HealthRegion.schedule(for: .uk, month: 2).isEmpty)
        XCTAssertFalse(HealthRegion.schedule(for: .au, month: 2).isEmpty)
        XCTAssertNotNil(HealthRegion.screeningCue(for: .cn, month: 18))

        // Preterm corrected age (< 37w) vs full-term (>= 37w)
        let birth = Day(y: 2026, m: 1, d: 1)
        let today = Day(y: 2026, m: 5, d: 1)
        XCTAssertFalse(Age.isPreterm(39))
        XCTAssertTrue(Age.isPreterm(34))
        XCTAssertNil(Age.corrected(birth: birth, gestationalWeeks: 39, today: today))
        let actual = Age.on(birth: birth, today: today)
        let preterm = try XCTUnwrap(Age.corrected(birth: birth, gestationalWeeks: 34, today: today))
        XCTAssertLessThan(preterm.months, actual.months)

        // 3-state observation & WHO motor spectrum
        XCTAssertEqual(ObservationState.allCases.count, 3)
        XCTAssertEqual(WHOMotorWindow.all.count, 6)

        // Handover offline codec privacy filter
        XCTAssertTrue(HandoverWebCodec.containsSensitiveMedicalTerms("发烧 38.5℃ 吃美林"))
        XCTAssertFalse(HandoverWebCodec.containsSensitiveMedicalTerms("晚饭后拍嗝，状态很好"))

        // NursingDayBreakdown left/right counts, durations, lastSide & bottle totals
        let d = Day(y: 2026, m: 10, d: 19)
        let sampleLogs: [LogEntry] = [
            LogEntry(type: LogType.nurse, start: t(19, 8, 0), end: t(19, 8, 10), side: "l"),
            LogEntry(type: LogType.nurse, start: t(19, 8, 10), end: t(19, 8, 16), side: "r"),
            LogEntry(type: LogType.nurse, start: t(19, 11, 0), end: t(19, 11, 12), side: "l"),
            LogEntry(type: LogType.bottle, start: t(19, 14, 0), amount: 120),
            LogEntry(type: LogType.sleep, start: t(19, 15, 0), end: t(19, 16, 30))
        ]
        let breakdown = NursingDayBreakdown.compute(logs: sampleLogs, on: d)
        XCTAssertEqual(breakdown.leftCount, 2)
        XCTAssertEqual(breakdown.leftSeconds, 22 * 60, accuracy: 1.0)
        XCTAssertEqual(breakdown.rightCount, 1)
        XCTAssertEqual(breakdown.rightSeconds, 6 * 60, accuracy: 1.0)
        XCTAssertEqual(breakdown.bottleCount, 1)
        XCTAssertEqual(breakdown.bottleMl, 120)
        XCTAssertEqual(breakdown.lastSide, "l")
        XCTAssertEqual(try XCTUnwrap(breakdown.avgFeedGapSeconds), 3 * 3600, accuracy: 1.0)

        // Bilingual Land titles & DayChapter 4-period categorization & LampHubFilter
        XCTAssertEqual(Land.meadow.name, L10n.t("草地", "Meadow"))
        let chapters = DayChapter.build(day: d, logs: sampleLogs)
        XCTAssertEqual(chapters.count, 2) // morning + afternoon
        XCTAssertEqual(LampHubFilter.filter(sampleLogs, by: LampHubFilter.feedKey).count, 4)
        XCTAssertEqual(LampHubFilter.filter(sampleLogs, by: LogType.sleep).count, 1)
    }
}
