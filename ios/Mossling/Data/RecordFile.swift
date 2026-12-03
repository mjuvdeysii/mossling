import SwiftUI
import UniformTypeIdentifiers

/// The family's record file: `json()` writes the canonical iOS nested schema (`"app": "mossling"`, `"mossling": {...}`),
/// while `load()` imports both iOS nested and Android flat exports (`root["mossling"] == nil`). Also exports readable
/// summaries (`summary()`) and spreadsheet CSV (`csv()`).
enum RecordFile {
    private static func safeInt64(_ v: Double) -> Int64 {
        guard v.isFinite else { return 0 }
        return Int64(max(-9e15, min(9e15, v)))
    }

    static func json(_ app: AppModel, _ j: JournalFile.Body, foods: [FoodRecord] = [], capsules: [TimeCapsule] = []) -> Data {
        // everything set and recorded on this phone: the child, the companion, the appearance, the week's shelf, the
        // month records (observed, played, vaccines and check-ups), every entry, every measurement, and what is being
        // timed right now. Android reads the keys it knows and leaves the rest.
        var settings: [String: Any] = ["companion": app.companion.rawValue, "theme": app.theme.rawValue, "nightLight": app.nightLight,
                                       "tactileSounds": app.tactileSounds, "artStyle": app.artStyle.rawValue,
                                       "journal": app.journal, "shelf": app.shelf]
        if let b = app.birth { settings["birth"] = String(format: "%04d-%02d-%02d", b.y, b.m, b.d) }
        if let s = app.sex { settings["sex"] = s }
        if let l = app.look { settings["look"] = l }
        if !app.nickname.isEmpty { settings["nickname"] = app.nickname }
        if let gw = app.gestationalWeeks { settings["gestationalWeeks"] = gw }
        if !app.graduatedModules.isEmpty { settings["graduatedModules"] = Array(app.graduatedModules).sorted() }
        if app.careModeActive { settings["careModeActive"] = true }
        if !app.healthRegionRaw.isEmpty { settings["healthRegion"] = app.healthRegionRaw }
        if !app.observationStates.isEmpty { settings["observationStates"] = app.observationStates.mapValues(\.rawValue) }
        let ticks = app.ticks.values.map { ["key": $0.key, "month": $0.month, "kind": $0.kind, "label": $0.label, "at": safeInt64($0.at)] as [String: Any] }
        let logs = j.logs.map { e -> [String: Any] in
            var o: [String: Any] = ["type": e.type, "start": safeInt64(e.start)]
            if let v = e.end { o["end"] = safeInt64(v) }; if let v = e.amount { o["amount"] = v }; if let v = e.side { o["side"] = v }; if let v = e.detail { o["detail"] = v }
            return o
        }
        let logIds = j.logs.map(\.id.uuidString)
        let measures = j.measures.map { m -> [String: Any] in
            var o: [String: Any] = ["at": safeInt64(m.at)]
            if let v = m.weightG { o["weightG"] = v }; if let v = m.lengthMm { o["lengthMm"] = v }; if let v = m.headMm { o["headMm"] = v }
            return o
        }
        let firsts = j.firsts.map { f -> [String: Any] in
            var o: [String: Any] = ["id": f.id.uuidString, "at": safeInt64(f.at), "title": f.title]
            if let v = f.key { o["key"] = v }; if let v = f.note, !v.isEmpty { o["note"] = v }
            return o
        }
        let timers = j.timers.map { t -> [String: Any] in
            var o: [String: Any] = ["type": t.type, "start": safeInt64(t.start), "pausedTotal": safeInt64(t.pausedTotal), "carried": safeInt64(t.carried), "carriedPause": safeInt64(t.carriedPause)]
            if let v = t.side { o["side"] = v }; if let v = t.pausedAt { o["pausedAt"] = safeInt64(v) }
            if !t.sessionEntryIDs.isEmpty { o["sessionEntryIDs"] = t.sessionEntryIDs.map(\.uuidString) }
            if t.detached { o["detached"] = true }
            return o
        }
        let foodsPayload: [[String: Any]] = foods.sorted { $0.foodId < $1.foodId }.map { f -> [String: Any] in
            ["foodId": f.foodId, "firstTastedEpochDay": f.firstTastedEpochDay, "reaction": f.reaction.rawValue,
             "note": f.note, "watchSkin": f.watchSkin, "times": max(1, f.times)]
        }
        let capsulesPayload: [[String: Any]] = capsules.sorted { $0.writtenAt > $1.writtenAt }.map { c -> [String: Any] in
            var o: [String: Any] = ["id": c.id.uuidString, "title": c.title, "body": c.body, "writtenAt": safeInt64(c.writtenAt),
                                    "writtenAgeLabel": c.writtenAgeLabel, "seal": c.seal.rawValue]
            if let u = c.unlockEpochDay { o["unlockEpochDay"] = u }
            if let op = c.openedAt { o["openedAt"] = safeInt64(op) }
            return o
        }
        let payload: [String: Any] = ["v": 1, "settings": settings, "ticks": ticks, "logs": logs, "logIds": logIds, "measures": measures, "firsts": firsts, "timers": timers, "foods": foodsPayload, "capsules": capsulesPayload]
        let root: [String: Any] = ["app": "mossling", "v": 1, "at": ISO8601DateFormatter().string(from: Date()), "mossling": payload]
        return (try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])) ?? Data()
    }

    enum Failure: Error { case notOurs, saveFailed }

    /// Reads a record file and replaces what is on the phone with it.
    @MainActor
    static func load(_ data: Data, into app: AppModel, journal: JournalStore, foodStore: FoodAtlasStore? = nil, capsuleStore: CapsuleStore? = nil) throws {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawApp = root["app"] as? String,
              rawApp.caseInsensitiveCompare("mossling") == .orderedSame else { throw Failure.notOurs }
        let isAndroidFlat = (root["mossling"] as? [String: Any]) == nil
        let m: [String: Any]
        if let nested = root["mossling"] as? [String: Any] {
            m = nested
        } else if rawApp == "Mossling"
                    || root["logs"] != nil
                    || root["ticks"] != nil
                    || root["settings"] != nil
                    || root["measures"] != nil
                    || root["firsts"] != nil {
            m = root
        } else {
            throw Failure.notOurs
        }
        func normCR(_ raw: String) -> String {
            raw.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        }
        func validSex(_ raw: Any?) -> String? {
            guard let v = raw as? String, v == "girl" || v == "boy" else { return nil }
            return v
        }
        func num(_ v: Any?) -> Double? {
            guard let n = v as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
            let x = n.doubleValue
            return x.isFinite ? x : nil
        }
        func safeInt(_ v: Any?) -> Int? {
            guard let x = num(v), x >= -9e15, x <= 9e15 else { return nil }
            return Int(x)
        }
        func posInt(_ v: Any?) -> Int? { safeInt(v).flatMap { $0 > 0 ? $0 : nil } }
        let minValidMs: Double = -2_208_988_800_000   // 1900-01-01
        let maxValidMs: Double = 4_102_444_800_000    // 2100-01-01
        func validMs(_ v: Any?) -> Double? {
            guard let x = num(v), x >= minValidMs, x <= maxValidMs else { return nil }
            return x
        }
        func validEpochDay(_ v: Any?) -> Int? {
            guard let d = safeInt(v), (-25_567...47_847).contains(d) else { return nil }
            return d
        }
        let s = m["settings"] as? [String: Any] ?? [:]
        func setting(_ key: String) -> Any? { s[key] ?? m[key] }
        var parsedBirth: Day? = nil
        if let b = setting("birth") as? String {
            let p = b.split(separator: "-").compactMap { Int($0) }
            if p.count == 3, (1900...2100).contains(p[0]), (1...12).contains(p[1]), (1...Day.daysIn(p[0], p[1])).contains(p[2]) {
                parsedBirth = Day(y: p[0], m: p[1], d: p[2])
            }
        }
        func dictArray(_ raw: Any?) throws -> [[String: Any]]? {
            guard let raw, !(raw is NSNull) else { return nil }
            guard let arr = raw as? [Any] else { throw Failure.notOurs }
            var out: [[String: Any]] = []
            out.reserveCapacity(arr.count)
            for elem in arr {
                guard let dict = elem as? [String: Any] else { throw Failure.notOurs }
                out.append(dict)
            }
            return out
        }
        let validTickKinds: Set<String> = [TickKind.did, TickKind.observed, TickKind.vaccine, TickKind.checkup]
        let validLogTypes: Set<String> = Set(LogType.buttons).union([LogType.play]).subtracting([LogType.growth])
        func mappedTickKind(_ raw: String) -> String {
            guard isAndroidFlat else { return raw }
            switch raw {
            case "o": return TickKind.observed
            case "c": return TickKind.checkup
            default: return raw
            }
        }
        func mappedTickKey(_ rawKey: String, mappedKind: String) -> String {
            guard isAndroidFlat else { return rawKey }
            let parts = rawKey.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count == 3 else { return rawKey }
            return "\(parts[0]):\(mappedKind):\(parts[2])"
        }
        func validSide(_ raw: Any?) -> String? {
            guard let side = raw as? String, side == "l" || side == "r" else { return nil }
            return side
        }
        let ticks = (try dictArray(m["ticks"]) ?? []).compactMap { t -> Tick? in
            guard let rawKey = t["key"] as? String, let mo = safeInt(t["month"]), (0...60).contains(mo),
                  let rawKind = t["kind"] as? String else { return nil }
            let kind = mappedTickKind(rawKind)
            guard validTickKinds.contains(kind) else { return nil }
            let key = mappedTickKey(rawKey, mappedKind: kind)
            return Tick(key: key, month: mo, kind: kind, label: normCR(t["label"] as? String ?? ""), at: validMs(t["at"]) ?? 0)
        }
        var body = JournalFile.Body()
        let savedLogIds = (m["logIds"] as? [Any])?.map { ($0 as? String) ?? "" } ?? []
        var seenLogIDs: Set<UUID> = []
        body.logs = (try dictArray(m["logs"]) ?? []).enumerated().compactMap { idx, o in
            guard let type = o["type"] as? String, validLogTypes.contains(type), let start = validMs(o["start"]) else { return nil }
            let rawEnd = validMs(o["end"])
            let clampedEnd = rawEnd.flatMap { $0 >= start ? $0 : nil }
            let lid = (idx < savedLogIds.count ? UUID(uuidString: savedLogIds[idx]) : nil)
                ?? (o["id"] as? String).flatMap(UUID.init(uuidString:))
                ?? UUID()
            guard seenLogIDs.insert(lid).inserted else { return nil }
            let rawAmt = safeInt(o["amount"])
            let boundedAmt: Int? = switch type {
            case LogType.bottle: rawAmt.flatMap { (1...1_000).contains($0) ? $0 : nil }
            case LogType.temp: rawAmt.flatMap { (300...450).contains($0) ? $0 : nil }
            default: rawAmt.flatMap { (0...100_000).contains($0) ? $0 : nil }
            }
            return LogEntry(id: lid, type: type, start: start, end: clampedEnd, amount: boundedAmt, side: validSide(o["side"]), detail: (o["detail"] as? String).map(normCR))
        }
        body.measures = (try dictArray(m["measures"]) ?? []).compactMap { o in
            guard let at = validMs(o["at"]) else { return nil }
            let w = posInt(o["weightG"]).flatMap { (400...30_000).contains($0) ? $0 : nil }
            let l = posInt(o["lengthMm"]).flatMap { (250...1_300).contains($0) ? $0 : nil }
            let h = posInt(o["headMm"]).flatMap { (200...650).contains($0) ? $0 : nil }
            guard w != nil || l != nil || h != nil else { return nil }
            return Measure(at: at, weightG: w, lengthMm: l, headMm: h)
        }
        let rawFirsts: [First] = (try dictArray(m["firsts"]) ?? []).compactMap { o in
            guard let at = validMs(o["at"]), let rawTitle = o["title"] as? String else { return nil }
            let title = normCR(rawTitle)
            guard !title.isEmpty else { return nil }
            let fid = (o["id"] as? String).flatMap(UUID.init(uuidString:)) ?? UUID()
            return First(id: fid, at: at, key: o["key"] as? String, title: title, note: (o["note"] as? String).map(normCR))
        }
        var seenFirstIDs: Set<UUID> = []
        body.firsts = rawFirsts.filter { seenFirstIDs.insert($0.id).inserted }
        let rawTimers: [RunningTimer] = (try dictArray(m["timers"]) ?? []).compactMap { o in
            guard let type = o["type"] as? String, LogType.timed.contains(type), let start = validMs(o["start"]) else { return nil }
            let pausedAt = validMs(o["pausedAt"]).flatMap { $0 >= start ? $0 : nil }
            let sessionIDs = (o["sessionEntryIDs"] as? [String])?.compactMap(UUID.init(uuidString:)) ?? []
            let detached = o["detached"] as? Bool ?? false
            return RunningTimer(type: type, start: start, side: validSide(o["side"]), pausedAt: pausedAt, pausedTotal: max(0, min(7 * 86_400_000, num(o["pausedTotal"]) ?? 0)),
                                carried: max(0, min(7 * 86_400_000, num(o["carried"]) ?? 0)), carriedPause: max(0, min(7 * 86_400_000, num(o["carriedPause"]) ?? 0)),
                                sessionEntryIDs: sessionIDs, detached: detached)
        }
        var seenTimerTypes: Set<String> = []
        body.timers = rawTimers.filter { seenTimerTypes.insert($0.type).inserted }
        func isValidFoodID(_ raw: String) -> Bool {
            !raw.isEmpty && raw.count <= 64 && raw.unicodeScalars.allSatisfy { scalar in
                ("a"..."z").contains(scalar) || ("A"..."Z").contains(scalar) || ("0"..."9").contains(scalar) || scalar == "_" || scalar == "-"
            }
        }
        let rawFoods = try dictArray(m["foods"])
        let parsedFoods: [FoodRecord]? = rawFoods?.compactMap { o in
            guard let foodId = o["foodId"] as? String, isValidFoodID(foodId),
                  let epochDay = validEpochDay(o["firstTastedEpochDay"]),
                  let reactionRaw = o["reaction"] as? String,
                  let reaction = FoodReaction(rawValue: reactionRaw) else { return nil }
            return FoodRecord(
                foodId: foodId,
                firstTastedEpochDay: epochDay,
                reaction: reaction,
                note: normCR(o["note"] as? String ?? ""),
                watchSkin: o["watchSkin"] as? Bool ?? false,
                times: max(1, safeInt(o["times"]) ?? 1)
            )
        }
        let rawCapsules = try dictArray(m["capsules"])
        let decodedCapsules: [TimeCapsule]? = rawCapsules?.compactMap { o in
            guard let rawTitle = o["title"] as? String, let rawCapBody = o["body"] as? String else { return nil }
            let title = normCR(rawTitle)
            let capBody = normCR(rawCapBody)
            guard !title.isEmpty, !capBody.isEmpty,
                  let writtenAt = validMs(o["writtenAt"]) else { return nil }
            let unlockEpoch: Int?
            if let rawUnlock = o["unlockEpochDay"], !(rawUnlock is NSNull) {
                guard let u = safeInt(rawUnlock) else { return nil }
                unlockEpoch = max(-25_567, min(47_847, u))
            } else {
                unlockEpoch = nil
            }
            let opened = validMs(o["openedAt"]).flatMap { $0 >= writtenAt ? $0 : nil }
            let id = (o["id"] as? String).flatMap(UUID.init(uuidString:)) ?? UUID()
            let seal = (o["seal"] as? String).flatMap(CapsuleSeal.init(rawValue:)) ?? .gold
            return TimeCapsule(
                id: id,
                title: title,
                body: capBody,
                writtenAt: writtenAt,
                writtenAgeLabel: normCR(o["writtenAgeLabel"] as? String ?? ""),
                unlockEpochDay: unlockEpoch,
                openedAt: opened,
                seal: seal
            )
        }
        let parsedCapsules: [TimeCapsule]? = decodedCapsules.map { list in
            var seenCapIDs: Set<UUID> = []
            return list.filter { seenCapIDs.insert($0.id).inserted }
        }
        // Persist all data stores transactionally with raw-disk/memory rollback before mutating AppModel or pruning media.
        let prevFoods = foodStore.map { Array($0.records.values) }
        let prevFoodFailed = foodStore?.loadFailed ?? false
        let prevFoodBytes = foodStore?.snapshotRawDiskBytes()
        let prevCapsules = capsuleStore?.items
        let prevCapFailed = capsuleStore?.loadFailed ?? false
        let prevCapBytes = capsuleStore?.snapshotRawDiskBytes()
        var wroteFoods = false
        var wroteCapsules = false
        func rollbackStores() {
            if wroteCapsules, let capsuleStore {
                if !capsuleStore.restoreRawDiskSnapshot(prevCapBytes, wasFailed: prevCapFailed), let prevCapsules {
                    _ = capsuleStore.replaceAll(prevCapsules)
                }
            }
            if wroteFoods, let foodStore {
                if !foodStore.restoreRawDiskSnapshot(prevFoodBytes, wasFailed: prevFoodFailed), let prevFoods {
                    _ = foodStore.replaceAll(prevFoods, pruneStickers: false)
                }
            }
        }
        // Optional modern modules (`foods`, `capsules`):
        // - Backups explicitly containing `"foods": [...]` or `"capsules": [...]` replace (or clear if empty `[]`).
        // - Legacy backups omitting those keys preserve existing iOS First Foods & Time Capsules.
        if let parsedFoods, let foodStore {
            guard foodStore.replaceAll(parsedFoods, pruneStickers: false) else { throw Failure.saveFailed }
            wroteFoods = true
        }
        if let parsedCapsules, let capsuleStore {
            guard capsuleStore.replaceAll(parsedCapsules) else {
                rollbackStores()
                throw Failure.saveFailed
            }
            wroteCapsules = true
        }
        guard journal.replaceAll(body) else {
            rollbackStores()
            throw Failure.saveFailed
        }
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil {
            let validFirsts = Set(body.firsts.map(\.id))
            FirstPhotoStore.prune(keeping: validFirsts)
            FirstVoiceStore.prune(keeping: validFirsts)
            if let parsedFoods, let foodStore, foodStore.isDefaultStore {
                FoodStickerStore.prune(keeping: Set(parsedFoods.map(\.foodId)))
            }
        }
        app.birth = parsedBirth
        app.sex = validSex(setting("sex"))
        app.nickname = normCR(setting("nickname") as? String ?? "")
        app.companion = (setting("companion") as? String).flatMap { raw in
            Kind.allCases.first { $0.rawValue.caseInsensitiveCompare(raw) == .orderedSame }
        } ?? .moss
        app.look = validSex(setting("look"))
        app.theme = (setting("theme") as? String).flatMap { ThemeMode(rawValue: $0.lowercased()) } ?? .system
        app.nightLight = setting("nightLight") as? Bool ?? true
        app.tactileSounds = setting("tactileSounds") as? Bool ?? true
        app.artStyle = (setting("artStyle") as? String).flatMap(ArtStyle.init(rawValue:)) ?? .vinyl
        app.shelf = normCR(setting("shelf") as? String ?? "")
        app.pick = ""
        app.session = ""
        app.gestationalWeeks = safeInt(setting("gestationalWeeks")).flatMap { Age.isPreterm($0) ? $0 : nil }
        app.graduatedModules = Set(setting("graduatedModules") as? [String] ?? [])
        app.dismissedGraduations = []
        app.careModeActive = setting("careModeActive") as? Bool ?? false
        app.healthRegionRaw = (setting("healthRegion") as? String).flatMap { HealthRegion(rawValue: $0)?.rawValue } ?? ""
        let obsRaw = setting("observationStates") as? [String: String] ?? [:]
        var obsMap: [String: ObservationState] = [:]
        for (k, raw) in obsRaw {
            if let st = ObservationState(rawValue: raw) { obsMap[k] = st }
        }
        let filteredTicks = ticks.filter { obsMap[$0.key] != .askDoctor }
        app.replaceTicks(filteredTicks)
        app.replaceObservationStates(obsMap)
        let hasRecords = !body.logs.isEmpty || !body.measures.isEmpty || !body.firsts.isEmpty
        app.journal = (setting("journal") as? Bool ?? false) || hasRecords
    }

    /// Everything recorded, as a document a paediatrician can read, or that a parent can hand to an AI assistant to look
    /// at: who the child is, the growth measurements with WHO percentiles, a day-by-day summary, what was noted and done
    /// month by month, and every entry in order. The app makes no assessment of its own; this is the record, in words.
    static func summary(_ app: AppModel, _ j: JournalFile.Body, foods: [FoodRecord] = []) -> Data {
        func date(_ ms: Double) -> String { let d = Day(Date(timeIntervalSince1970: ms / 1000)); return String(format: "%04d-%02d-%02d", d.y, d.m, d.d) }
        func time(_ ms: Double) -> String { hm(Date(timeIntervalSince1970: ms / 1000)) }
        var o = L10n.t("# 摸索台灯 · 成长与照护记录\n\n", "# Moss & Otto · Growth & care record\n\n")
        o += L10n.t("导出时间：\(date(JournalFile.now())) \(time(JournalFile.now()))\n\n", "Exported: \(date(JournalFile.now())) \(time(JournalFile.now()))\n\n")
        o += L10n.t("## 孩子\n\n", "## Child\n\n")
        let cleanName = app.nickname
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "|", with: L10n.t("／", "/"))
        o += L10n.t("- 小名：\(cleanName.isEmpty ? "未填写" : cleanName)\n", "- Name: \(cleanName.isEmpty ? "Not set" : cleanName)\n")
        let sexText = app.sex == "girl" ? L10n.t("女", "Girl") : app.sex == "boy" ? L10n.t("男", "Boy") : L10n.t("未填写", "Not set")
        o += L10n.t("- 性别：\(sexText)\n", "- Sex: \(sexText)\n")
        if let b = app.birth, let actual = app.actualAge {
            o += String(format: L10n.t("- 出生日期：%04d-%02d-%02d\n", "- Date of birth: %04d-%02d-%02d\n"), b.y, b.m, b.d)
            o += L10n.t("- 今天（实际月龄）：满 \(actual.months) 个月 \(actual.days) 天\n", "- Today (actual age): \(actual.months) mo \(actual.days) d\n")
            if let gw = app.gestationalWeeks, let ca = app.correctedAge {
                if app.isPreEDD {
                    o += L10n.t("- 出生孕周与矫正月龄：\(gw) 周 · 待产矫正期（距预产期 \(ca.toNext) 天）\n", "- Gestational & corrected age: \(gw) weeks · Pre-EDD (\(ca.toNext)d to 40w due date)\n")
                } else {
                    o += L10n.t("- 出生孕周与矫正月龄：\(gw) 周 · 满 \(ca.months) 个月 \(ca.days) 天\n", "- Gestational & corrected age: \(gw) weeks · \(ca.months) mo \(ca.days) d\n")
                }
            }
        } else { o += L10n.t("- 出生日期：未填写\n", "- Date of birth: Not set\n") }
        o += L10n.t("\n## 说明\n\n记录由家长在摸索台灯中自行录入，应用不做发育评估或医疗判断。可交给儿科医生参考；也可以交给 AI 助手，请它在说明自身局限的前提下帮助整理和提出值得向医生询问的问题。生长百分位按世界卫生组织儿童生长标准（2006）计算。\n", "\n## About this record\n\nEntries were logged by the parent in Moss & Otto. The app does not assess development or offer medical advice. You can share this document with a pediatrician, or with an AI assistant to help organize notes and prepare questions for a doctor (noting its own limitations). Growth percentiles follow the WHO Child Growth Standards (2006).\n")

        let pipe = L10n.t("／", "/")
        let listSep = L10n.t("；", "; ")
        func mdCell(_ s: String) -> String {
            s.replacingOccurrences(of: "|", with: pipe)
                .replacingOccurrences(of: "\r\n", with: " ")
                .replacingOccurrences(of: "\r", with: " ")
                .replacingOccurrences(of: "\n", with: " ")
        }

        // firsts
        let fs = j.firsts.sorted { $0.at < $1.at }
        if !fs.isEmpty {
            o += L10n.t("\n## 第一次\n\n| 日期 | 月龄 | 第一次 | 备注 |\n|---|---|---|---|\n", "\n## Firsts\n\n| Date | Age | First | Note |\n|---|---|---|---|\n")
            for f in fs {
                let d = Day(f.date)
                let age = app.birth.map { b in Firsts.age(from: b, to: d) } ?? ""
                o += String(format: "| %04d-%02d-%02d | ", d.y, d.m, d.d) + mdCell(age) + " | " + mdCell(Firsts.displayTitle(f)) + " | " + mdCell(f.note ?? "") + " |\n"
            }
        }

        // first foods
        if !foods.isEmpty {
            let sortedFoods = foods.sorted { a, b in
                a.firstTastedEpochDay != b.firstTastedEpochDay ? a.firstTastedEpochDay < b.firstTastedEpochDay : a.foodId < b.foodId
            }
            let loved = sortedFoods.filter { $0.reaction == .loved }.count
            let watching = sortedFoods.filter(\.watchSkin).count
            let watchSuffix = watching > 0 ? L10n.t("，其中 \(watching) 项标记留意反应", ", \(watching) flagged to watch") : ""
            o += L10n.t("\n## 百味食盒（辅食探索）\n\n已尝 \(sortedFoods.count) / \(FoodItem.catalog.count) 种常见食材，\(loved) 种很喜欢\(watchSuffix)。\n\n| 初尝日期 | 食材 | 类别 | 反应 | 次数 | 致敏 / 留意 | 备注 |\n|---|---|---|---|---|---|---|\n", "\n## First Foods\n\n\(sortedFoods.count) / \(FoodItem.catalog.count) foods tasted, \(loved) loved\(watchSuffix).\n\n| Date | Food | Category | Reaction | Times | Allergen / Watch | Note |\n|---|---|---|---|---|---|---|\n")
            for r in sortedFoods {
                let d = r.firstTastedDay
                let item = FoodItem.item(id: r.foodId)
                let name = mdCell(item?.name ?? r.foodId)
                let cat = mdCell(item?.category.title ?? "")
                var flags: [String] = []
                if item?.isCommonAllergen == true { flags.append(L10n.t("常见致敏", "Allergen")) }
                if r.watchSkin { flags.append(L10n.t("留意反应", "Watch")) }
                let note = mdCell(r.note)
                o += "| " + String(format: "%04d-%02d-%02d", d.y, d.m, d.d) + " | " + name + " | " + cat + " | " + mdCell(r.reaction.title) + " | \(max(1, r.times)) | " + mdCell(flags.joined(separator: listSep)) + " | " + note + " |\n"
            }
        }

        // growth (preterm corrected age applied per measurement when chronological age at measurement < 24m)
        let ms = j.measures.sorted { $0.at < $1.at }
        if !ms.isEmpty {
            o += L10n.t("\n## 生长测量\n\n| 日期 | 月龄 | 体重（千克） | 身长 / 身高（厘米） | 头围（厘米） |\n|---|---|---|---|---|\n", "\n## Measurements\n\n| Date | Age (mo) | Weight (kg) | Length / Height (cm) | Head circumference (cm) |\n|---|---|---|---|---|\n")
            for m in ms {
                let measDay = Day(Date(timeIntervalSince1970: m.at / 1000))
                let devBirth: Day? = app.birth.map { b in
                    guard Age.isPreterm(app.gestationalWeeks), Age.on(birth: b, today: measDay).months < 24 else { return b }
                    return Age.correctedBirth(birth: b, gestationalWeeks: app.gestationalWeeks)
                }
                let months = devBirth.map { Double(measDay.epochDay - $0.epochDay) / 30.4375 }
                func cell(_ v: Int?, _ i: Indicator, _ k: Double) -> String {
                    guard let v, v > 0 else { return "" }
                    let x = Double(v) / k
                    let p = months.flatMap { mo in mo >= 0 && mo <= 36 && app.sex != nil ? app.growth.percentile(i, girl: app.girl, months: mo, value: x) : nil }
                    guard let p, p.isFinite else { return i.fmt(x) }
                    return L10n.t("\(i.fmt(x))（\(pctText(p))）", "\(i.fmt(x)) (\(pctText(p)))")
                }
                let ageStr = months.map { $0 >= 0 ? String(format: "%.1f", $0) : L10n.t("待产矫正期", "Pre-term") } ?? ""
                let row: [String] = [date(m.at), ageStr, cell(m.weightG, .weight, 1000), cell(m.lengthMm, .length, 10), cell(m.headMm, .head, 10)]
                o += "| \(row.joined(separator: " | ")) |\n"
            }
        }

        // day by day — pre-grouped by calendar day (including multi-day carryovers) capped to 1500 days
        let logs = j.logs.sorted { $0.start < $1.start }
        if let first = logs.first {
            o += L10n.t("\n## 每天汇总\n\n| 日期 | 喂奶次数 | 亲喂 | 瓶喂 | 睡眠 | 尿布（湿 / 便） | 体温最高 | 辅食 | 用药 |\n|---|---|---|---|---|---|---|---|---|\n", "\n## Daily totals\n\n| Date | Feeds | Nursing | Bottle | Sleep | Diapers (wet / dirty) | Peak temp | Solids | Medicine |\n|---|---|---|---|---|---|---|---|---|\n")
            let last = Day.today
            let minDayEpoch = max(Day(first.startDate).epochDay, last.epochDay - 1500)
            var byDay: [Int: [LogEntry]] = [:]
            for e in logs {
                let startDay = Day(e.startDate)
                if startDay.epochDay >= minDayEpoch && startDay.epochDay <= last.epochDay {
                    byDay[startDay.epochDay, default: []].append(e)
                }
                if let endMs = e.end, endMs > e.start {
                    var cur = startDay.plus(days: 1)
                    var steps = 0
                    while cur.epochDay <= last.epochDay && steps < 30 && endMs > cur.date.timeIntervalSince1970 * 1000 {
                        if cur.epochDay >= minDayEpoch {
                            byDay[cur.epochDay, default: []].append(e)
                        }
                        cur = cur.plus(days: 1)
                        steps += 1
                    }
                }
            }
            for ep in byDay.keys.sorted() {
                guard let day = byDay[ep], !day.isEmpty else { continue }
                let d = Day(epochDay: ep)
                let own = day.filter { !$0.carriedOver(into: d) }
                let feeds = day.feedCount(from: d.date.timeIntervalSince1970 * 1000)
                let nursed = day.filter { $0.type == LogType.nurse && $0.end != nil }.reduce(0.0) { $0 + $1.seconds(on: d) }
                let ml = own.filter { $0.type == LogType.bottle }.reduce(0) { $0 + ($1.amount ?? 0) }
                let sleep = day.filter { $0.type == LogType.sleep }.reduce(0.0) { $0 + $1.seconds(on: d) }
                let nap = own.filter { $0.type == LogType.diaper }
                let wet = nap.filter { $0.detail == "wet" || $0.detail == "both" }.count, dirty = nap.filter { $0.detail == "dirty" || $0.detail == "both" }.count
                let temp = own.filter { $0.type == LogType.temp }.compactMap(\.amount).max().map { L10n.temperature(tenthsC: $0) } ?? ""
                let solid = own.filter { $0.type == LogType.solid }.compactMap(\.detail).filter { !$0.isEmpty }.joined(separator: listSep)
                let med = own.filter { $0.type == LogType.medicine }.compactMap(\.detail).filter { !$0.isEmpty }.joined(separator: listSep)
                o += String(format: "| %04d-%02d-%02d ", d.y, d.m, d.d)
                let cells: [String] = ["\(feeds)", nursed > 0 ? minutesOf(nursed) : "", ml > 0 ? L10n.volume(ml: ml) : "", sleep > 0 ? minutesOf(sleep) : "",
                                       nap.isEmpty ? "" : L10n.t("\(nap.count)（\(wet) / \(dirty)）", "\(nap.count) (\(wet) / \(dirty))"), temp, mdCell(solid), mdCell(med)]
                o += "| \(cells.joined(separator: " | ")) |\n"
            }
        }

        // month records: what was marked, and the plays — from the records (a play's entries, by the child's month
        // on their date); a play marked done before plays were dated, only when it has no entries
        let ticks = app.ticks.values.sorted { $0.month != $1.month ? $0.month < $1.month : $0.at < $1.at }
        let kinds: [(String, String)] = [(TickKind.observed, L10n.t("留意到的表现", "Observed")), (TickKind.vaccine, L10n.t("已完成的接种", "Vaccines")), (TickKind.checkup, L10n.t("已完成的儿保", "Checkups"))]
        let playLogs = j.logs.filter { $0.type == LogType.play }.sorted { $0.start < $1.start }
        let codeOf = { (l: LogEntry) in (l.detail ?? "").split(separator: " ").first.map(String.init) ?? "" }
        var playedIn: [Int: [String]] = [:]
        if app.birth != nil {
            for l in playLogs {
                guard let m = app.developmentalBookMonth(on: Day(l.startDate)) else { continue }
                let name = mdCell(app.content.play(codeOf(l))?.name ?? String((l.detail ?? "").drop { $0 != " " }.dropFirst()))
                if !name.isEmpty && !(playedIn[m] ?? []).contains(name) { playedIn[m, default: []].append(name) }
            }
        }
        let logged = Set(playLogs.map(codeOf))
        for t in ticks where t.kind == TickKind.did {
            let code = String(t.key.split(separator: ":").last ?? "")
            let name = mdCell(t.label.isEmpty ? code : t.label)
            if !logged.contains(code) && !(playedIn[t.month] ?? []).contains(name) { playedIn[t.month, default: []].append(name) }
        }
        let months = Set(ticks.filter { $0.kind != TickKind.did }.map(\.month)).union(playedIn.keys).sorted()
        if !months.isEmpty {
            o += L10n.t("\n## 每个月记下的事\n", "\n## Monthly notes\n")
            for m in months {
                o += "\n### \(m == 0 ? L10n.t("出生", "Birth") : L10n.t("满 \(m) 个月", m == 1 ? "1 month" : "\(m) months"))\n\n"
                for (k, name) in kinds {
                    let items = ticks.filter { $0.month == m && $0.kind == k }
                    let labels: [String] = items.map { (t: Tick) -> String in mdCell(t.label.isEmpty ? t.key : t.label) }
                    if !items.isEmpty { o += L10n.t("- \(name)：\(labels.joined(separator: listSep))\n", "- \(name): \(labels.joined(separator: listSep))\n") }
                }
                if let p = playedIn[m], !p.isEmpty { o += L10n.t("- 一起玩过的活动：\(p.joined(separator: listSep))\n", "- Activities played: \(p.joined(separator: listSep))\n") }
            }
        }

        // every entry
        if !logs.isEmpty {
            o += L10n.t("\n## 全部记录（按时间）\n\n| 日期 | 开始 | 结束 | 类型 | 内容 |\n|---|---|---|---|---|\n", "\n## All entries\n\n| Date | Start | End | Type | Details |\n|---|---|---|---|---|\n")
            for e in logs {
                var what = e.summary
                if e.type == LogType.play { what = e.detail ?? "" }
                if e.type == LogType.nurse {
                    let side: String? = e.side == "l" ? L10n.t("左侧", "Left") : e.side == "r" ? L10n.t("右侧", "Right") : nil
                    let length: String? = e.end == nil ? nil : minutesOf(e.activeSeconds)
                    what = [side, length].compactMap { $0 }.joined(separator: " · ")
                }
                let row: [String] = [date(e.start), time(e.start), e.end.map(time) ?? "", LogType.name(e.type), mdCell(what)]
                o += "| \(row.joined(separator: " | ")) |\n"
            }
        }
        if !j.timers.isEmpty {
            let running: [String] = j.timers.map { (t: RunningTimer) -> String in L10n.t("\(LogType.name(t.type))，\(date(t.start)) \(time(t.start)) 开始", "\(LogType.name(t.type)), started \(date(t.start)) \(time(t.start))") }
            o += L10n.t("\n正在计时：\(running.joined(separator: listSep))\n", "\nActive timers: \(running.joined(separator: listSep))\n")
        }
        o += L10n.t("\n—— 来自 摸索台灯 Moss & Otto。应用内容仅供家庭养育参考，不能替代医生的诊断和建议。\n", "\n— Exported from Moss & Otto. Content is for everyday family reference only and does not replace medical advice or diagnosis.\n")
        return Data(o.utf8)
    }

    static func csv(_ j: JournalFile.Body) -> Data {
        func day(_ ms: Double) -> String { let d = Day(Date(timeIntervalSince1970: ms / 1000)); return String(format: "%04d-%02d-%02d", d.y, d.m, d.d) }
        func t(_ ms: Double) -> String { hm(Date(timeIntervalSince1970: ms / 1000)) }
        func q(_ v: String) -> String {
            let clean = v.replacingOccurrences(of: "\r\n", with: " ").replacingOccurrences(of: "\r", with: " ")
            let trimmedFirst = clean.drop(while: { $0 == " " || $0 == "\n" }).first
            let safe: String
            if let first = trimmedFirst, first == "=" || first == "+" || first == "-" || first == "@" || first == "\t" {
                safe = "'" + clean
            } else {
                safe = clean
            }
            return safe.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" }) ? "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : safe
        }
        var s = L10n.t("\u{FEFF}日期,开始,结束,时长（分钟）,类型,数量,单位,侧,详情\n", "\u{FEFF}Date,Start,End,Duration (min),Type,Amount,Unit,Side,Details\n")
        for e in j.logs.sorted(by: { $0.start < $1.start }) {
            let (amt, unit): (String, String) = e.type == LogType.bottle ? ("\(e.amount ?? 0)", L10n.t("毫升", "ml")) : e.type == LogType.temp ? (e.amount.map { String(format: "%.1f", Double($0) / 10) } ?? "", "°C") : ("", "")
            let side = e.side == "l" ? L10n.t("左", "Left") : e.side == "r" ? L10n.t("右", "Right") : ""
            let detail: String = if e.type == LogType.diaper {
                ["wet": L10n.t("湿", "Wet"), "dirty": L10n.t("便", "Dirty"), "both": L10n.t("湿和便", "Both")][e.detail ?? ""] ?? ""
            } else if e.type == LogType.nurse {
                e.pausedSeconds > 0 ? "paused:\(safeInt64(e.pausedSeconds * 1000))" : ""
            } else {
                e.detail ?? ""
            }
            let minutes = e.end != nil ? "\(safeInt64(max(0, e.activeSeconds / 60).rounded(.down)))" : ""
            s += [day(e.start), t(e.start), e.end.map(t) ?? "", minutes, q(LogType.name(e.type)), q(amt), q(unit), q(side), q(detail)].joined(separator: ",") + "\n"
        }
        for m in j.measures {
            if let w = m.weightG { s += [day(m.at), t(m.at), "", "", L10n.t("体重", "Weight"), String(format: "%.2f", Double(w) / 1000), L10n.t("千克", "kg"), "", ""].joined(separator: ",") + "\n" }
            if let l = m.lengthMm { s += [day(m.at), t(m.at), "", "", L10n.t("身长", "Length"), String(format: "%.1f", Double(l) / 10), L10n.t("厘米", "cm"), "", ""].joined(separator: ",") + "\n" }
            if let h = m.headMm { s += [day(m.at), t(m.at), "", "", L10n.t("头围", "Head"), String(format: "%.1f", Double(h) / 10), L10n.t("厘米", "cm"), "", ""].joined(separator: ",") + "\n" }
        }
        return Data(s.utf8)
    }
}

/// A file to hand to the system's save dialog.
struct DataFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
