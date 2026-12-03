import SwiftUI
import LocalAuthentication

/// Me: the family first (Moss the child and Otto the grown-up, and the child's details, edited in a sheet), the growth
/// book, then how the app looks, its features and the data. Nothing here repeats the home or the records.
struct YouView: View {
    @Environment(AppModel.self) private var app
    @Binding var path: NavigationPath
    @Environment(JournalStore.self) private var j
    @Environment(\.openURL) private var openURL
    @State private var message: String?

    /// Shared 8pt layout metrics locking every row in `YouView` onto one crisp 74pt left text spine (`16 + 44 + 14`).
    private enum MeMetrics {
        static let cardPadH: CGFloat = 16
        static let iconSlot: CGFloat = 44
        static let iconTextGap: CGFloat = 14
        static let dividerLead: CGFloat = cardPadH + iconSlot + iconTextGap // 74pt
        static let sectionGap: CGFloat = 24
    }

    var body: some View {
        @Bindable var app = app
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        ScrollView {
            VStack(alignment: .leading, spacing: MeMetrics.sectionGap) {
                // 1. Settings & local data
                let face = LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) || app.lock
                Section2(title: L10n.t("应用设置", "Settings")) {
                    VStack(spacing: 0) {
                        AppearanceRow()
                            .padding(.horizontal, MeMetrics.cardPadH).padding(.vertical, 10)
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        LanguageRow()
                            .padding(.horizontal, MeMetrics.cardPadH).padding(.vertical, 10)
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        SwitchRow(
                            title: L10n.t("晚上自动开夜灯", "Auto Night Lamp"),
                            detail: app.theme == .system ? "19:00–06:00" : L10n.t("外观选「自动」时生效", "Active when Theme is Auto"),
                            symbol: "lamp.desk.fill",
                            color: Palette.lampTint,
                            on: $app.nightLight,
                            resting: app.theme != .system
                        )
                        .disabled(app.theme != .system)
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        SwitchRow(
                            title: L10n.t("记录", "Care Log"),
                            detail: L10n.t("在「记录」页开启喂奶与睡眠轻记", "Enable feed & sleep logging under Log"),
                            symbol: "list.bullet.clipboard.fill",
                            color: Crayon.tangerine,
                            on: Binding(get: { app.journal }, set: { on in if !on || app.mayKeep() { app.journal = on } })
                        )
                        if face {
                            Divider().padding(.leading, MeMetrics.dividerLead)
                            SwitchRow(
                                title: Biometry.name,
                                detail: L10n.t("打开时解锁", "Unlock when opening"),
                                symbol: Biometry.symbol,
                                color: Crayon.leaf,
                                on: Binding(get: { app.lock }, set: { on in Biometry.turn(on) { app.lock = $0 } })
                            )
                        }
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        NavigationLink(value: Route.data) {
                            DataRow(
                                title: L10n.t("数据与离线备份", "Data & Local Backup"),
                                detail: L10n.t("导出 · 导入 · 清除；记录只存在这台手机上", "Export · Import · Clear; stored strictly on this iPhone"),
                                symbol: "square.and.arrow.up.on.square",
                                color: Crayon.sky
                            )
                        }
                        .buttonStyle(.toy)
                    }
                    .printCard(radius: Radius.card)
                }

                // 2. Story & Mosto Works brand (independent featured Story card + aligned Mosto 2.5D studio card)
                Section2(title: L10n.t("创作故事与品牌", "Story & Studio")) {
                    VStack(spacing: 12) {
                        NavigationLink(value: Route.story) {
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(L10n.t("摸索台灯的故事", "Moss & Otto's Story"))
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(L10n.t("孩子摸索，大人点灯 · 了解名字与理念", "They explore. You hold the light. Read our story"))
                                        .font(.caption)
                                        .foregroundStyle(Palette.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 4)
                                Duo(primary: app.companion, size: 48, mood: .open, look: CGPoint(x: -0.25, y: 0.1), poke: false)
                                    .frame(width: 66, height: 50, alignment: .bottom)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, MeMetrics.cardPadH).padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.toy)
                        .printCard(radius: Radius.card)

                        NavigationLink(value: Route.about) {
                            DataRow(
                                title: L10n.t("磨石工坊 · Mosto Works", "Mosto Works Studio"),
                                detail: L10n.t("独立离线软件工坊 · 版本 \(v)（\(b)）", "Independent offline studio · v\(v) (\(b))")
                            ) {
                                Image("CanonicalMosto25D")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 38, height: 38)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .shadow(color: Color.black.opacity(0.10), radius: 3, y: 1.5)
                                    .accessibilityHidden(true)
                            }
                        }
                        .buttonStyle(.toy)
                        .printCard(radius: Radius.card)
                    }
                }

                // 3. Legal, compliance, authoritative sources & direct contact
                Section2(title: L10n.t("法规合规与来源", "Legal, Privacy & Sources")) {
                    VStack(spacing: 0) {
                        NavigationLink(value: Route.sources) {
                            DataRow(
                                title: L10n.t("内容来源（43 项权威参考）", "Sources (43 Clinical References)"),
                                detail: L10n.t("WHO · AAP · CDC · NHS · 国家卫健委", "WHO · AAP · CDC · NHS · NHC"),
                                symbol: "books.vertical.fill",
                                color: Crayon.caramel
                            )
                        }
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        NavigationLink(value: Route.doc("PRIVACY")) {
                            DataRow(
                                title: L10n.t("隐私政策", "Privacy Policy"),
                                detail: L10n.t("纯本机离线 · 零追踪零上传", "100% offline · zero tracking"),
                                symbol: "hand.raised.fill",
                                color: Crayon.sky
                            )
                        }
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        NavigationLink(value: Route.doc("DISCLAIMER")) {
                            DataRow(
                                title: L10n.t("免责声明", "Disclaimer"),
                                detail: L10n.t("育儿参考说明 · 不替代医生诊断", "Parenting reference · not medical advice"),
                                symbol: "exclamationmark.shield.fill",
                                color: Crayon.tangerine
                            )
                        }
                        Divider().padding(.leading, MeMetrics.dividerLead)
                        NavigationLink(value: Route.doc("TERMS")) {
                            DataRow(
                                title: L10n.t("使用条款与许可", "Terms of Use"),
                                detail: L10n.t("服务协议与开源许可", "Terms & open-source credits"),
                                symbol: "doc.text.fill",
                                color: Crayon.pebble
                            )
                        }
                        if let web = Owner.websiteURL {
                            Divider().padding(.leading, MeMetrics.dividerLead)
                            Link(destination: web) {
                                DataRow(
                                    title: L10n.t("磨石工坊官网", "Official Website"),
                                    detail: Owner.websiteDisplay
                                ) {
                                    MostoBrandMarkBadge()
                                }
                            }
                        }
                        if !Owner.email.isEmpty {
                            Divider().padding(.leading, MeMetrics.dividerLead)
                            Button {
                                Owner.openSupportEmail(openURL: openURL, journal: j)
                            } label: {
                                DataRow(
                                    title: L10n.t("联系与反馈邮箱", "Support Email"),
                                    detail: Owner.email,
                                    symbol: "envelope.fill",
                                    color: Crayon.leaf
                                )
                            }
                        }
                    }
                    .buttonStyle(.toy)
                    .printCard(radius: Radius.card)
                }

                // 4. Restrained Mosto Works publication colophon
                VStack(spacing: 8) {
                    Image("MostoWorksLockup")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 26)
                        .opacity(0.88)
                        .accessibilityLabel(L10n.t("磨石工坊 Mosto Works", "Mosto Works"))
                    Text(L10n.t("纯本机离线 · 零追踪 · 版本 \(v)（\(b)）", "100% Offline · Zero Tracking · v\(v) (\(b))"))
                        .font(.caption2)
                        .foregroundStyle(Palette.secondaryText.opacity(0.85))
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)
                .padding(.bottom, 8)
            }
            .padding(.horizontal, MeMetrics.cardPadH).padding(.top, 8).padding(.bottom, 32)
        }
        .calmWhileScrolling()
        .pageBackground(tone: Crayon.lilac)
        .navigationTitle(L10n.t("我的", "Me"))
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) { Button(L10n.t("好", "OK")) {} }
    }

}

/// The family, at the top of 我的: who the app is for and who it is from. The child is Moss — at the child's own stage
/// (asleep in a leaf nest, sitting up, stepping along…), on the stone of the child's own month, on the hill of the
/// child's own year, as on the growth map — and the grown-up beside him is Otto with his lamp: 孩子摸索，大人点灯. By
/// night the child is home asleep and Otto's lamp comes on for a moment. Under the scene, the child: name, age, the day
/// count, the sex (for the WHO curves) and what this stretch of growing is about; then the two, each with their way of
/// being. Tap Moss and he giggles; 编辑 opens the child's details.
struct FamilyCard: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.lamp) private var night
    let edit: () -> Void
    @State private var giggles = 0

    private static let stretchZh = ["躺着看世界", "趴着抬起头", "坐起来看", "往前爬", "站起来", "迈开步子", "跑起来"]
    private static let stretchEn = ["Lying & watching", "Lifting head", "Sitting up", "Crawling", "Standing", "First steps", "Running"]

    var body: some View {
        let baby = app.babyMonth ?? 0
        VStack(alignment: .leading, spacing: 10) {
            // the scene beside who the child is, not over it (the growth map is the big picture of the hill)
            HStack(alignment: .top, spacing: 12) {
                BabyPortrait(month: baby, sex: app.sex, giggle: giggles)
                    .frame(width: type.isAccessibilitySize ? 84 : 96, height: type.isAccessibilitySize ? 84 : 96)
                    .contentShape(Circle())
                    .onTapGesture { giggles += 1 }
                    .sensoryFeedback(.impact(weight: .light), trigger: giggles)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(app.nickname.isEmpty ? L10n.t("宝宝", "Baby") : app.nickname).font(.title3.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        Button(action: edit) {
                            Label(L10n.t("编辑", "Edit"), systemImage: "pencil").font(.caption.weight(.semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Capsule().fill(Palette.accentFill))
                                .contentShape(Capsule().inset(by: -8))
                        }
                        .buttonStyle(.toy)
                        .accessibilityLabel(L10n.t("编辑宝宝信息", "Edit baby info"))
                    }
                    if let a = app.age {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Ticking(text: "\(a.months)").font(Typeface.numerals(24, relativeTo: .title2, weight: .bold))
                            Text(L10n.t("个月", "mo")).font(.subheadline.weight(.semibold)).fixedSize()
                            if a.days > 0 {
                                Ticking(text: "\(a.days)").font(Typeface.numerals(18, relativeTo: .headline, weight: .bold)).padding(.leading, 4)
                                Text(L10n.t("天", "d")).font(.subheadline.weight(.semibold)).fixedSize()
                            }
                        }
                        .fixedSize()
                        .foregroundStyle(Palette.accent)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(a.days > 0 ? L10n.t("\(a.months) 个月 \(a.days) 天", "\(a.months) months \(a.days) days") : L10n.t("\(a.months) 个月", "\(a.months) months"))
                        .accessibilityAddTraits(.isStaticText)
                    }
                    if !type.isAccessibilitySize { facts }
                }
            }
            if type.isAccessibilitySize { facts }
            Divider()
            // who keeps the child company in the app: Moss or Otto, chosen here (tap the chosen one and it answers)
            CompanionPicker()
        }
        .padding(14)
        .printCard(radius: Radius.card)
    }

    /// The child's facts as small chips that wrap (never a line that scrolls sideways).
    private var facts: some View {
        let birth = app.birth.map { b in L10n.t("\(b.y)年\(b.md)出生", "Born \(b.ymd)") }
        let lived = app.age.map { L10n.t("第 \($0.lived) 天", "Day \($0.lived)") }
        let pretermNote: String? = app.correctedAge.map { ca in
            L10n.t("矫正 \(ca.months) 月 \(ca.days) 天（\(app.gestationalWeeks)周）", "Corrected \(ca.months)m \(ca.days)d (\(app.gestationalWeeks)w)")
        }
        let sex = app.sex == "boy" ? L10n.t("男孩", "Boy") : app.sex == "girl" ? L10n.t("女孩", "Girl") : nil
        let idx = GrowingChild.stage(app.babyMonth ?? 0)
        let stage = app.age.map { _ in L10n.t("这一段：" + Self.stretchZh[idx], "Now: " + Self.stretchEn[idx]) }
        return FlowRow(spacing: 10, lineSpacing: 3) {
            if let birth { chip(birth, "calendar") } else {
                Button(action: edit) { chip(L10n.t("填写出生日期", "Add birthday"), "calendar.badge.plus", strong: true) }.buttonStyle(.toy)
            }
            if let lived { chip(lived, "sun.max") }
            if let pretermNote { chip(pretermNote, "sparkles", strong: true) }
            if let sex { chip(sex, "figure.child") } else {
                Button(action: edit) { chip(L10n.t("填写性别", "Add sex"), "plus", strong: true) }.buttonStyle(.toy)
            }
            if let stage { chip(stage, "leaf") }
        }
    }

    private func chip(_ t: String, _ symbol: String, strong: Bool = false) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol).font(.caption2.weight(.bold)).accessibilityHidden(true)
            Text(t).font(.caption2.weight(.semibold)).fixedSize()
        }
        .foregroundStyle(strong ? Palette.accent : Palette.secondaryText)
        .padding(.horizontal, strong ? 7 : 0).padding(.vertical, strong ? 3 : 1)
        .background(Capsule().fill(strong ? Palette.accent.opacity(0.12) : .clear))
    }

}

/// The child's own portrait: the child at this stage of growing, framed in a round of the child's colour — a rosy pink
/// with a small flower for a girl, a sky blue with a little boat for a boy, a warm gold when not said. (The growth map
/// is the landscape; this is the face.) Tapped, the child giggles.
private struct BabyPortrait: View {
    let month: Int, sex: String?, giggle: Int
    @Environment(\.lamp) private var lamp
    var body: some View {
        let girl = sex == "girl", boy = sex == "boy"
        let tone = girl ? Crayon.pink : boy ? Crayon.sky : Crayon.sunflower
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(RadialGradient(colors: [tone.opacity(lamp ? 0.5 : 0.32), tone.opacity(lamp ? 0.22 : 0.14)], center: UnitPoint(x: 0.5, y: 0.35), startRadius: 0, endRadius: s * 0.6))
                // the figures carry a margin: the child is drawn larger so it fills the round, sitting on its lower edge
                GrowingChild(month: month, giggle: giggle)
                    .frame(width: s * 1.15, height: s * 1.15)
                    .offset(y: s * 0.12)
                    .frame(width: s, height: s)
                    .clipShape(Circle())
                Circle().strokeBorder(Color.white.opacity(lamp ? 0.25 : 0.9), lineWidth: 2.5)
            }
            .frame(width: s, height: s)
            .overlay(alignment: .topTrailing) {
                if girl || boy {
                    Image(systemName: girl ? "camera.macro" : "sailboat.fill")
                        .font(.system(size: s * 0.14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: s * 0.3, height: s * 0.3)
                        .background(Circle().fill(tone))
                        .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                        .offset(x: 2, y: -2)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement().accessibilityAddTraits(.isImage)
        .accessibilityLabel(sex == "girl" ? L10n.t("女宝宝", "Baby girl") : sex == "boy" ? L10n.t("男宝宝", "Baby boy") : L10n.t("宝宝", "Baby"))
    }
}

/// The companion for the app — the one at the child's side on the pages, in the records and on the widgets: Moss or
/// Otto, side by side in one row, each with a word on their way of being. The chosen one stands on a spot of light;
/// tapping the other brings it forward, tapping the chosen one makes it answer.
private struct CompanionPicker: View {
    @Environment(AppModel.self) private var app
    @Environment(\.lamp) private var lamp
    @State private var cheer = 0
    @Environment(\.dynamicTypeSize) private var type
    /// Side by side at the standard sizes; one above the other at the accessibility sizes, so a name is never broken.
    private var layout: AnyLayout { type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8)) }
    var body: some View {
        layout {
            ForEach(Kind.allCases, id: \.self) { k in
                let on = app.companion == k
                Button {
                    if on { cheer += 1 } else { withAnimation(.spring(response: 0.42, dampingFraction: 0.62)) { app.companion = k }; cheer += 1 }
                } label: {
                    HStack(alignment: .center, spacing: 6) {
                        Creature(kind: k, mood: on ? .happy : .open, look: CGPoint(x: k == .moss ? 0.6 : -0.6, y: 0.1), lid: k == .otto && lamp ? 0.5 : nil,
                                 alive: on, poke: false, arms: on && cheer % 2 == 1 ? .cheer : .rest, glow: k == .otto && lamp)
                            .frame(width: (on ? 40 : 32) * k.scale, height: (on ? 40 : 32) * k.scale)
                            .frame(width: 44, height: 44, alignment: .bottom)
                            .background(alignment: .bottom) {
                                if on { Ellipse().fill(RadialGradient(colors: [(lamp ? Palette.amber : Palette.bead).opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 24)).frame(width: 46, height: 10).offset(y: 3) }
                            }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(k.rawValue).font(.subheadline.weight(on ? .bold : .semibold)).foregroundStyle(on ? Color.primary : Palette.secondaryText)
                            Text(k.trait).font(.caption2).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous).fill(on ? Palette.accent.opacity(lamp ? 0.18 : 0.08) : .clear))
                    .contentShape(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
                }
                .buttonStyle(.toy)
                .accessibilityLabel(L10n.t("陪伴伙伴 \(k.rawValue)，\(k.trait)", "Companion \(k.rawValue), \(k.trait)")).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: cheer)
    }
}

/// A titled group on the 我的 page: a small heading over its content.
private struct Section2<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                GoldBead(size: 7)
                Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Palette.secondaryText)
            }
            .padding(.leading, 4).accessibilityAddTraits(.isHeader)
            content
        }
    }
}

/// One appearance to choose, as a small living window of it: 日光 with its sunlight, seeds and grassy hill moving,
/// 夜灯 with the lamp's glow breathing and motes rising, 自动 half of each. The chosen one is ringed and ticked.
private struct Swatch: View {
    let mode: ThemeMode
    let on: Bool
    let pick: () -> Void
    var body: some View {
        Button(action: pick) {
            ZStack(alignment: .bottom) {
                preview
                    .frame(height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.chip, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Radius.chip, style: .continuous).strokeBorder(on ? Palette.accent : Color.secondary.opacity(0.2), lineWidth: on ? 2.5 : 1))
                    .overlay(alignment: .topTrailing) {
                        if on { Image(systemName: "checkmark.circle.fill").font(.caption2).foregroundStyle(.white, Palette.accentFill).padding(3) }
                    }
                // the name on the window itself, on a small plate that reads on day and night alike
                HStack(spacing: 2) {
                    Image(systemName: mode == .light ? "sun.max.fill" : mode == .dark ? "lamp.desk.fill" : "circle.lefthalf.filled")
                        .font(.system(size: 8, weight: .bold)).foregroundStyle(mode == .light ? Crayon.ink(Crayon.sunflower) : mode == .dark ? Palette.lampTint : Palette.secondaryText)
                    Text(mode.label).font(.caption2.weight(on ? .bold : .semibold)).foregroundStyle(.primary)
                }
                .padding(.horizontal, 5).padding(.vertical, 1)
                .background(Palette.card.opacity(0.94), in: Capsule())
                .padding(.bottom, 3)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.toy)
        .accessibilityLabel(mode.label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
    @ViewBuilder private var preview: some View {
        switch mode {
        case .light: day
        case .dark: night
        case .system: HStack(spacing: 0) { day; night }
        }
    }
    private var day: some View {
        ZStack { Color(hex: 0xFBF7F0); DayAir(tone: Crayon.sunflower, scale: 0.45) }
    }
    private var night: some View {
        ZStack { Palette.lampPage; LampGlow(scale: 0.16); Motes(scale: 0.45) }
    }
}

/// Warm porcelain/ceramic icon tile matching the 3D soft-clay stickers' gentle volume, highlight rim & shadow —
/// eliminating harsh flat black SF Symbols on saturated circles.
private struct WarmCeramicIcon: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 34
    @Environment(\.lamp) private var lamp
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = lamp || scheme == .dark
        let top = dark ? Color(hex: 0x2A3558) : Color(hex: 0xFCF8F0)
        let bottom = dark ? Color(hex: 0x1B2340) : Color(hex: 0xEFE6D8)
        let rim = dark ? Color.white.opacity(0.16) : Color.white.opacity(0.95)
        let glyphColor = dark ? tint.mix(with: .white, by: 0.35) : Crayon.ink(tint)

        ZStack {
            Circle()
                .fill(LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    Circle()
                        .fill(RadialGradient(colors: [tint.opacity(dark ? 0.22 : 0.16), .clear], center: .topLeading, startRadius: 2, endRadius: size * 0.72))
                )
                .overlay(
                    Circle()
                        .strokeBorder(rim, lineWidth: 1.1)
                )
                .shadow(color: Color(hex: 0x6B4A2B).opacity(dark ? 0.32 : 0.14), radius: 4, y: 2)

            Image(systemName: symbol)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(glyphColor)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Official Mosto Works SVG mark seated on the same warm porcelain medallion so it harmonizes with the 3D sticker family.
private struct MostoBrandMarkBadge: View {
    var size: CGFloat = 34
    @Environment(\.lamp) private var lamp
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = lamp || scheme == .dark
        let top = dark ? Color(hex: 0x2A3558) : Color(hex: 0xFCF8F0)
        let bottom = dark ? Color(hex: 0x1B2340) : Color(hex: 0xEFE6D8)
        let rim = dark ? Color.white.opacity(0.16) : Color.white.opacity(0.95)

        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(rim, lineWidth: 1.1)
                )
                .shadow(color: Color(hex: 0x6B4A2B).opacity(dark ? 0.32 : 0.14), radius: 4, y: 2)

            Image("MostoWorksMark")
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.64, height: size * 0.64)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// One settings row with a switch: fixed 44×44 icon slot + 14pt gap so every title shares the exact 74pt left spine.
private struct SwitchRow: View {
    let title: String, detail: String, symbol: String, color: Color
    @Binding var on: Bool
    /// Resting (the choice is made elsewhere): the icon and the switch fade, the words stay readable — the detail says why.
    var resting = false
    var body: some View {
        Toggle(isOn: $on) {
            HStack(spacing: 14) {
                IconTile(symbol: symbol, color: color, size: 30, round: true)
                    .opacity(resting ? 0.45 : 1)
                    .frame(width: 44, height: 44, alignment: .center)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(detail).font(.caption).foregroundStyle(Palette.secondaryText).monospacedDigit()
                }
            }
        }
        .tint(Palette.accent)
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
}

/// One row of a settings/compliance card: fixed 44×44 icon slot + 14pt gap locking onto the exact 74pt left spine.
private struct DataRow<Icon: View>: View {
    let title: String
    let detail: String
    @ViewBuilder let icon: () -> Icon

    init(title: String, detail: String, @ViewBuilder icon: @escaping () -> Icon) {
        self.title = title
        self.detail = detail
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 14) {
            icon()
                .frame(width: 44, height: 44, alignment: .center)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

private extension DataRow where Icon == IconTile {
    init(title: String, detail: String, symbol: String, color: Color) {
        self.title = title
        self.detail = detail
        self.icon = { IconTile(symbol: symbol, color: color, size: 30, round: true) }
    }
}

/// The child: name, date of birth, sex — set once, edited here.
struct ProfileSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var date = Calendar.current.date(byAdding: .month, value: -3, to: Date())!
    @State private var hasBirth = false
    var body: some View {
        NavigationStack {
            Form {
                // the child's own portrait at the head of the sheet, as on 我的
                Section {
                    HStack { Spacer(); BabyPortrait(month: app.babyMonth ?? 0, sex: app.sex, giggle: 0).frame(width: 92, height: 92); Spacer() }
                        .listRowBackground(Color.clear)
                }
                Section {
                    LabeledContent(L10n.t("小名", "Nickname")) {
                        TextField(L10n.t("小名", "Nickname"), text: Binding(get: { app.nickname }, set: { app.nickname = String($0.prefix(12)) })).multilineTextAlignment(.trailing)
                    }
                    DatePicker(L10n.t("出生日期", "Birthday"), selection: $date, in: Calendar.current.date(byAdding: .year, value: -4, to: Date())!...Date(), displayedComponents: .date)
                        .onChange(of: date) { _, _ in hasBirth = true }
                    Picker(L10n.t("性别", "Sex"), selection: Binding(get: { app.sex ?? "" }, set: { app.sex = $0.isEmpty ? nil : $0 })) {
                        Text(L10n.t("不填", "Not set")).tag(""); Text(L10n.t("男孩", "Boy")).tag("boy"); Text(L10n.t("女孩", "Girl")).tag("girl")
                    }
                    Picker(L10n.t("出生孕周", "Gestational Age"), selection: Binding(get: { app.gestationalWeeks }, set: { app.gestationalWeeks = $0 })) {
                        Text(L10n.t("足月（≥37 周）", "Full term (≥37w)")).tag(40)
                        ForEach((24...36).reversed(), id: \.self) { w in
                            Text(L10n.t("\(w) 周（早产）", "\(w)w (Preterm)")).tag(w)
                        }
                    }
                } footer: { Text(L10n.t("性别只用于选择 WHO 生长曲线和称呼（她 / 他）。早产（<37 周）按 AAP 建议在 2 岁内自动按矫正月龄呈现发育参考，接种与儿保仍按实际月龄。", "Sex is only used for WHO growth curves and pronouns. For preterm babies (<37w), developmental guides use corrected age up to 24 months per AAP, while vaccines follow actual age.")) }
            }
            .scrollContentBackground(.hidden)
            .pageBackground(tone: Crayon.lilac)
            .navigationTitle(L10n.t("宝宝", "Baby")).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L10n.t("完成", "Done"), systemImage: "checkmark") { if hasBirth { app.birth = Day(date) }; dismiss() } } }
            .onAppear { if let b = app.birth { date = b.date } }
        }
        .presentationDetents([.large])
    }
}

private var stamp: String { let d = Day.today; return String(format: "%04d%02d%02d", d.y, d.m, d.d) }

/// About, in the order a parent asks: what this is (the name and its story), who made it and how (AI-assisted, with
/// the content's sources), the documents, help. Every row is the same shape: an icon tile, one name, a chevron.
struct AboutView: View {
    @Environment(AppModel.self) private var app
    @Environment(JournalStore.self) private var j
    @Environment(\.openURL) private var openURL
    @State private var replay = false
    @State private var hops = 0
    @State private var lamp = false
    @State private var story = false
    var body: some View {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
        List {
            // the two and the name in one row, the line about the app under them; tap the two and they hop, and on
            // the third tap they take you into their story (the page names no way in)
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 14) {
                        Image("CanonicalMosto25D")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Color.black.opacity(0.12), radius: 5, y: 2)
                            .storyKnock(hops: $hops, lamp: $lamp) { story = true }
                        VStack(alignment: .leading, spacing: 4) {
                            Image("MostoWorksLockup")
                                .resizable()
                                .scaledToFit()
                                .frame(height: 22)
                                .accessibilityLabel(L10n.t("磨石工坊 Mosto Works", "Mosto Works"))
                            Text(L10n.t("摸索台灯 · 孩子摸索，大人点灯", "Moss & Otto · They explore. You hold the light."))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.accent)
                            Text(L10n.t("版本 \(v)（\(b)）· 纯本机离线", "v\(v) (\(b)) · 100% Offline"))
                                .font(.caption)
                                .foregroundStyle(Palette.secondaryText)
                                .monospacedDigit()
                        }
                        Spacer(minLength: 0)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 6, leading: 4, bottom: 2, trailing: 4))
            }
            Section {
                row(Route.sources, L10n.t("内容来源", "Sources"), "books.vertical.fill", Crayon.caramel)
                row(Route.licenses, L10n.t("许可与致谢", "Licenses & Credits"), "checkmark.seal.fill", Crayon.aqua)
            } header: { Text(L10n.t("制作", "Craft")) }
            Section(L10n.t("条款与法规", "Legal & Privacy")) {
                row(Route.doc("TERMS"), L10n.t("使用条款", "Terms of Use"), "doc.text.fill", Crayon.pebble)
                row(Route.doc("PRIVACY"), L10n.t("隐私政策", "Privacy Policy"), "hand.raised.fill", Crayon.sky)
                row(Route.doc("DISCLAIMER"), L10n.t("免责声明", "Disclaimer"), "exclamationmark.shield.fill", Crayon.tangerine)
            }
            Section {
                if let web = Owner.websiteURL {
                    Link(destination: web) {
                        Label {
                            Text(L10n.t("磨石工坊官网", "Mosto Works Website"))
                        } icon: {
                            MostoBrandMarkBadge(size: 30)
                        }
                    }
                    .tint(.primary)
                }
                if !Owner.email.isEmpty {
                    Button {
                        Owner.openSupportEmail(openURL: openURL, journal: j)
                    } label: {
                        Label { Text(L10n.t("反馈与联系邮箱", "Support Email")) } icon: { IconTile(symbol: "envelope.fill", color: Crayon.leaf) }
                    }
                    .tint(.primary)
                }
                Button { Guide.replayNextLaunch(); replay = true } label: {
                    Label { Text(L10n.t("重新显示使用提示", "Reset Tips")) } icon: { IconTile(symbol: "lightbulb.fill", color: Crayon.sunflower) }
                }
                .tint(.primary).disabled(replay)
            } header: { Text(L10n.t("帮助与联系", "Support")) } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if replay { Text(L10n.t("下次打开应用时，使用提示会重新出现。", "Tips will appear again next time you open the app.")) }
                    Text(L10n.t("磨石工坊 · Mosto Works · \(Owner.email)", "Mosto Works · \(Owner.email)")).font(.caption).foregroundStyle(Palette.secondaryText)
                    if let icp = Bundle.main.infoDictionary?["MosslingICP"] as? String, !icp.isEmpty {
                        Link("ICP备案号：\(icp)", destination: URL(string: "https://beian.miit.gov.cn/")!).font(.footnote.weight(.semibold))
                    }
                }
                .padding(.top, 4)
            }
        }
        .listSectionSpacing(.compact)
        .contentMargins(.top, 0, for: .scrollContent)
        .scrollContentBackground(.hidden).pageBackground()
        .navigationDestination(isPresented: $story) { StoryView() }
        .navigationTitle(L10n.t("关于摸索台灯", "About Moss & Otto")).navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ r: Route, _ t: String, _ sym: String, _ c: Color) -> some View {
        NavigationLink(value: r) { Label { Text(t) } icon: { IconTile(symbol: sym, color: c) } }
    }
}

/// The name, told: the opening scene still, then what 摸索 and 台灯 mean, what the app does and does not do, and that
/// the story goes on past 36 months (docs/IP.md).
struct StoryView: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // the hidden door between the two worlds: tap this picture ten times quickly and colour runs from it into the 2D
                // world of build 196; in it, keep a finger moving on the picture for three seconds to come back
                StyleDoor {
                    LampScene(play: false)
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                }
                Text(L10n.t("孩子摸索，大人点灯", "They explore. You hold the light.")).font(.title2.weight(.bold))
                // the two names as two cards to turn over: each face shows who it is and a line; turned, the whole of it
                HStack(alignment: .top, spacing: 10) {
                    pair(
                        L10n.t("摸索", "Moss"),
                        L10n.t("孩子", "Child"),
                        L10n.t("用手、用嘴、用眼睛摸索世界", "Explores with hands, mouth & eyes"),
                        L10n.t("0–3 岁的孩子用手、用嘴、用眼睛摸索世界，每个月都会摸到一点新的东西。Moss 的名字取自「摸索」，头上的新芽一直在长。", "Children 0–3 explore the world with their hands, mouth, and eyes, discovering something new every month. Moss's little sprout keeps growing right alongside them."),
                        Palette.moss,
                        .moss
                    )
                    pair(
                        L10n.t("台灯", "Otto"),
                        L10n.t("大人", "Grown-up"),
                        L10n.t("不替人走路，只把桌面照亮", "Never walks for them — only lights the table"),
                        L10n.t("台灯不替人走路，只把桌面照亮，安静地陪在旁边。Otto 头顶的金色灯珠就是这盏灯。", "A lamp never walks for the child — it simply lights the table and stays quietly nearby. Otto's warm golden bead is that light."),
                        Palette.rod,
                        .otto
                    )
                }
                .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .top, spacing: 8) {
                    thing("square.grid.2x2.fill", Crayon.sunflower, L10n.t("一起玩", "Play Together"), L10n.t("一步步的图", "Step-by-step"), L10n.t("首页每天推荐一个这个月适合的活动，点开就是一步步的图。", "One age-fitted activity every day with calm step-by-step picture guides."))
                    thing("leaf.fill", Crayon.leaf, L10n.t("看\(app.ta)长大", "Watch Them Grow"), L10n.t("一月一站", "Monthly stops"), L10n.t("0–36 个月，一个月一站，共 37 站；成长册留下每一站的样子。", "37 monthly stations from birth to 3 years, kept in your growth book."))
                    thing("list.bullet.clipboard.fill", Crayon.tangerine, L10n.t("记下来", "Light Log"), L10n.t("可选 · 只存本机", "Optional · Local"), L10n.t("喂奶、睡眠、尿布一点即记（可选），只保存在这部手机里。", "One-tap feed, sleep, and diaper notes — optional and stored strictly on this iPhone."))
                }
                .fixedSize(horizontal: false, vertical: true)
                Text(L10n.t(
                    "陪 0–3 岁的孩子一起玩，看\(app.ta == "孩子" ? "着" : app.ta)一个月一个月长大，把每一天记下来。这里不打分，不比较，也不催促；每个孩子都按自己的节奏，一个月长出一点新的样子。",
                    "Play with your 0–3 year old, watch them grow month by month, and keep a quiet log of each day. No scores, no comparisons, and no rushing — every child unfolds at their own pace."
                ))
                    .font(.subheadline).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
                StoryGoesOn(primary: app.companion)
            }
            .padding(.horizontal, 16).padding(.bottom, 32)
        }
        .pageBackground()
        .navigationTitle(L10n.t("摸索台灯的故事", "Moss & Otto's Story")).navigationBarTitleDisplayMode(.inline)
    }

    private func pair(_ word: String, _ who: String, _ line: String, _ text: String, _ c: Color, _ k: Kind) -> some View {
        TurnCard(label: L10n.t("\(word)，属于\(who)。\(text)", "\(word), for \(who). \(text)")) {
            VStack(spacing: 6) {
                Creature(kind: k, look: CGPoint(x: k == .moss ? 0.6 : -0.6, y: 0.2), alive: true)
                    .frame(width: 54 * k.scale, height: 54 * k.scale).frame(height: 84, alignment: .bottom)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(word).font(.title3.weight(.bold)).foregroundStyle(c)
                    Text(L10n.t("属于" + who, who)).font(.caption).foregroundStyle(Palette.secondaryText)
                }
                Text(line).font(.footnote).foregroundStyle(.primary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        } back: {
            Text(text).font(.footnote).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func thing(_ sym: String, _ c: Color, _ t: String, _ line: String, _ d: String) -> some View {
        TurnCard(label: "\(t)。\(d)", radius: 18, padding: 10) {
            VStack(alignment: .leading, spacing: 6) {
                IconTile(symbol: sym, color: c, size: 30)
                Text(t).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(line).font(.caption).foregroundStyle(Palette.secondaryText).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } back: {
            Text(d).font(.caption).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// A card that turns over when tapped: a picture and a line on its face, the whole of it on the back — the page says
/// little until it is touched. Both faces take the size of the larger; under Reduce Motion it simply changes face.
struct TurnCard<Front: View, Back: View>: View {
    let label: String
    var radius: CGFloat = 22
    var padding: CGFloat = 14
    @ViewBuilder let front: Front
    @ViewBuilder let back: Back
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var turned = false
    var body: some View {
        ZStack {
            front.opacity(turned ? 0 : 1)
            back.opacity(turned ? 1 : 0).rotation3DEffect(.degrees(reduce ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .card(Palette.card, radius: radius, padding: padding)
        .rotation3DEffect(.degrees(turned && !reduce ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(reduce ? nil : .spring(duration: 0.55, bounce: 0.2)) { turned.toggle() } }
        .sensoryFeedback(.selection, trigger: turned)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

/// A Markdown document from the repository (terms, privacy, disclaimer, changelog), set as a document.
struct DocView: View {
    let name: String
    @Environment(JournalStore.self) private var j
    @Environment(\.openURL) private var openURL
    var body: some View {
        let resourceName = L10n.isEnglish && Bundle.main.url(forResource: "\(name)_EN", withExtension: "md") != nil ? "\(name)_EN" : name
        let raw = (Bundle.main.url(forResource: resourceName, withExtension: "md").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? L10n.t("读取不到这份文件。", "Document not found."))
            .replacingOccurrences(of: "安卓应用", with: "应用")
        let lines = Owner.fill(raw).components(separatedBy: "\n")
        // a table's first row (the one followed by |---|) names the columns; it is not an entry
        let heads = Set(lines.indices.filter { i in i + 1 < lines.count && lines[i].hasPrefix("|") && lines[i + 1].replacingOccurrences(of: " ", with: "").hasPrefix("|---") })
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(lines.enumerated()), id: \.offset) { i, l in if !heads.contains(i) { docLine(l) } }
            }
            .padding(.horizontal, 20).padding(.bottom, 40)
        }
        .environment(\.openURL, OpenURLAction { url in
            if url.scheme?.lowercased() == "mailto" {
                Owner.openMailURL(url, openURL: openURL, journal: j)
                return .handled
            }
            return .systemAction
        })
        .pageBackground()
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func docLine(_ l: String) -> some View {
        if l.hasPrefix("# ") { Text(l.dropFirst(2)).font(.largeTitle.weight(.bold)).padding(.bottom, 8) }
        else if l.hasPrefix("## ") { Text(l.dropFirst(3)).font(.title3.weight(.bold)).padding(.top, 18) }
        else if l.hasPrefix("- ") { HStack(alignment: .firstTextBaseline, spacing: 8) { Text("•").foregroundStyle(Palette.secondaryText); Text(rich(String(l.dropFirst(2)))).font(.body) } }
        else if let r = l.range(of: #"^\d+\. "#, options: .regularExpression) {
            HStack(alignment: .firstTextBaseline, spacing: 8) { Text(l[r].trimmingCharacters(in: .whitespaces)).font(.body.monospacedDigit()).foregroundStyle(Palette.secondaryText).frame(width: 24, alignment: .leading); Text(rich(String(l[r.upperBound...]))).font(.body) }
        }
        else if l.hasPrefix("|") {
            let cells = l.trimmingCharacters(in: CharacterSet(charactersIn: "|")).components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            if !cells.allSatisfy({ $0.hasPrefix("---") }) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rich(cells.first ?? "")).font(.headline)
                    ForEach(Array(cells.dropFirst().enumerated()), id: \.offset) { _, c in Text(rich(c)).font(.subheadline).foregroundStyle(Palette.secondaryText) }
                }
                .card(Palette.card, radius: 18, padding: 14)
            }
        }
        else if l.hasPrefix("适用于") || l.hasPrefix("生效日期") { Text(l).font(.footnote).foregroundStyle(Palette.secondaryText) }
        else if l.isEmpty { Color.clear.frame(height: 2) }
        else { Text(rich(l)).font(.body) }
    }
}

/// Every source the content draws on, numbered (43 authoritative references including WHO, AAP/CDC, UK NHS, AU NIP & China NHC).
struct SourcesView: View {
    @Environment(AppModel.self) private var app
    private var allItems: [Source] {
        app.content.sources + [
            Source(
                code: "WHO-2006",
                org: "World Health Organization",
                title: L10n.t("WHO Child Growth Standards：体重、身长 / 身高、头围的年龄别标准", "WHO Child Growth Standards: weight, length/height, and head circumference for age"),
                date: "2006",
                url: "https://www.who.int/tools/child-growth-standards",
                checked: L10n.t("用于生长曲线百分位绘图（纯离线内置计算）", "Bundled offline for growth percentile curves")
            ),
            Source(
                code: "UK-NHS",
                org: "UK National Health Service (NHS)",
                title: L10n.t("NHS 常规儿童免疫接种时间表与 Healthy Child Programme 发育访视指南", "NHS Routine Childhood Vaccinations & Healthy Child Programme Schedule"),
                date: "2025",
                url: "https://www.nhs.uk/vaccinations/nhs-vaccinations-and-when-to-have-them/",
                checked: L10n.t("用于英国 (NHS) 儿保与免疫日程参考", "Used for UK (NHS) regional immunization & checkup schedule")
            ),
            Source(
                code: "AU-NIP",
                org: "Australian Government Department of Health (NIP)",
                title: L10n.t("澳大利亚国家免疫计划 (National Immunisation Program) 儿童接种时间表", "Australian National Immunisation Program (NIP) Childhood Schedule"),
                date: "2025",
                url: "https://www.health.gov.au/topics/immunisation/when-to-get-vaccinated/national-immunisation-program-schedule",
                checked: L10n.t("用于澳大利亚 (NIP) 儿保与免疫日程参考", "Used for Australia (NIP) regional immunization & checkup schedule")
            ),
        ]
    }
    var body: some View {
        let items = allItems
        List {
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { i, s in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) { Text("\(i + 1)").font(.footnote.monospacedDigit()).foregroundStyle(Palette.secondaryText).frame(minWidth: 22, alignment: .leading); Text(s.org).font(.headline) }
                        Text(s.title).font(.subheadline)
                        Text([s.date, s.checked].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "；")).font(.caption).foregroundStyle(Palette.secondaryText)
                        if let u = s.url, let url = URL(string: u), !u.isEmpty { Link(u, destination: url).font(.caption).lineLimit(2) }
                    }
                    .padding(.vertical, 2)
                }
            } header: { Text(L10n.t("参考文献 · \(items.count) 项", "References · \(items.count) Sources")) } footer: {
                Text(L10n.t("育儿内容整理自公开发布的权威机构资料，每一条都注明来源；本应用仅供参考，不替代医生诊断与治疗。", "Parenting guidance is compiled from public clinical authorities with explicit citations. For reference only; not medical advice."))
            }
        }
        .scrollContentBackground(.hidden).pageBackground()
        .navigationTitle(L10n.t("内容来源", "Sources"))
    }
}

struct LicensesView: View {
    var body: some View {
        List {
            Section(L10n.t("制作", "Craft")) {
                row(L10n.t("摸索台灯 · 磨石工坊", "Moss & Otto · Mosto Works"), L10n.t("由磨石工坊（Mosto Works）独立构思与出品，纯本机离线、零追踪。", "Independently crafted by Mosto Works. 100% offline, zero tracking."), "Mosto Works")
            }
            Section(L10n.t("数据", "Data")) {
                row("WHO Child Growth Standards", L10n.t("按世界卫生组织的使用条款引用", "Referenced under World Health Organization terms of use"), "© World Health Organization")
            }
            Section(L10n.t("系统框架", "Frameworks")) {
                row("SwiftUI · Swift Charts · WidgetKit · ActivityKit", "Apple SDK", "© Apple Inc.")
            }
        }
        .scrollContentBackground(.hidden).pageBackground()
        .navigationTitle(L10n.t("许可与致谢", "Licenses & Credits"))
    }
    private func row(_ a: String, _ b: String, _ c: String) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(a).font(.subheadline.weight(.semibold)); Text(b).font(.footnote); Text(c).font(.caption).foregroundStyle(Palette.secondaryText) }
    }
}

/// What the phone unlocks with, named as the phone names it: 面容 ID, 触控 ID, or the passcode.
enum Biometry {
    private static var type: LABiometryType {
        let c = LAContext()
        _ = c.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return c.biometryType
    }
    static var name: String {
        switch type {
        case .faceID: L10n.t("面容 ID", "Face ID")
        case .touchID: L10n.t("触控 ID", "Touch ID")
        case .opticID: L10n.t("视控 ID", "Optic ID")
        default: L10n.t("密码", "Passcode")
        }
    }
    /// The lock is turned on only after the owner of the phone confirms once (Face ID is asked when it is first used,
    /// with its purpose in NSFaceIDUsageDescription); turning it off needs nothing.
    static func turn(_ on: Bool, _ set: @escaping (Bool) -> Void) {
        guard on else { set(false); return }
        LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: L10n.t("打开应用锁", "Enable App Lock")) { ok, _ in
            DispatchQueue.main.async { set(ok) }
        }
    }
    static var symbol: String {
        switch type { case .faceID: "faceid"; case .touchID: "touchid"; case .opticID: "opticid"; default: "lock.fill" }
    }
}

/// Who stands behind the app, from the build settings (MOSSLING_DEVELOPER, MOSSLING_EMAIL): named in the documents
/// and reached by 反馈问题. Until they are set, the documents point to what every App Store page has — the
/// developer's name and its 「App 支持」 link — never a placeholder, and never a site that needs an account.
enum Owner {
    private static func value(_ key: String) -> String {
        (Bundle.main.infoDictionary?[key] as? String ?? "").trimmingCharacters(in: .whitespaces)
    }
    static var developer: String { value("MosslingDeveloper") }
    static var email: String { value("MosslingEmail") }
    static var website: String { value("MosslingWebsite") }
    static var websiteURL: URL? { website.isEmpty ? nil : URL(string: website) }
    static var supportURL: URL? { websiteURL?.appendingPathComponent("support.html") }
    static var privacyURL: URL? { websiteURL?.appendingPathComponent("privacy.html") }
    static var termsURL: URL? { websiteURL?.appendingPathComponent("terms.html") }
    static var licensesURL: URL? { websiteURL?.appendingPathComponent("licenses.html") }
    static var websiteDisplay: String { website.isEmpty ? L10n.t("本应用 App Store 页面", "the App Store page") : website }
    /// How to reach the developer, as the documents say it — using a real Markdown `mailto:` link.
    static var contact: String {
        email.isEmpty
            ? L10n.t("本应用 App Store 页面上的「App 支持」链接", "the App Support link on the App Store page")
            : L10n.t("电子邮件 ", "email ") + "[\(email)](mailto:\(email))"
    }
    /// 反馈问题 opens mail; with no address yet there is no button (the documents name the App Store page instead).
    static var contactURL: URL? { email.isEmpty ? nil : URL(string: "mailto:" + email) }
    static var developerName: String { developer.isEmpty ? L10n.t("本应用 App Store 页面上显示的开发者", "the developer listed on the App Store page") : developer }

    /// Opens `mailto:` via the system mail client; if no mail client is configured, copies the address and shows a calm Toast.
    @MainActor
    static func openSupportEmail(openURL: OpenURLAction, journal: JournalStore) {
        guard let url = contactURL else { return }
        openMailURL(url, openURL: openURL, journal: journal)
    }

    @MainActor
    static func openMailURL(_ url: URL, openURL: OpenURLAction, journal: JournalStore) {
        let address = url.absoluteString
            .replacingOccurrences(of: "mailto:", with: "", options: .caseInsensitive)
            .components(separatedBy: "?").first ?? email
        openURL(url) { accepted in
            if !accepted {
                UIPasteboard.general.string = address
                journal.toast = Toast(
                    type: LogType.note,
                    text: L10n.t("已复制邮箱：\(address)", "Copied email: \(address)"),
                    restore: nil
                )
            }
        }
    }
    /// A document with the developer, contact and website put in.
    static func fill(_ text: String) -> String {
        text
            .replacingOccurrences(of: "{{DEVELOPER}}", with: developerName)
            .replacingOccurrences(of: "{{CONTACT}}", with: contact)
            .replacingOccurrences(of: "{{WEBSITE}}", with: websiteDisplay)
    }
}

private struct LanguageRow: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    private var label: some View {
        HStack(spacing: 14) {
            WarmCeramicIcon(symbol: "globe", tint: Crayon.sky, size: 34)
                .frame(width: 44, height: 44, alignment: .center)
            Text(L10n.t("语言", "Language")).font(.subheadline.weight(.semibold))
        }
    }
    private var pills: some View {
        HStack(spacing: 4) {
            ForEach([(AppLanguage.system, L10n.t("自动", "Auto")), (.zh, "中文"), (.en, "EN")], id: \.0) { lang, title in
                let on = app.language == lang
                Button {
                    withAnimation(.snappy) { app.language = lang }
                } label: {
                    Text(title)
                        .font(.caption.weight(on ? .bold : .semibold))
                        .foregroundStyle(on ? .white : .primary)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(on ? Palette.accentFill : Palette.fill))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
    var body: some View {
        if type.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { label; pills }
        } else {
            HStack(spacing: 10) { label; Spacer(minLength: 4); pills }
        }
    }
}

/// 外观: three small living windows (日光 / 夜灯 / 自动). At the standard sizes they sit beside the word; at the
/// accessibility sizes they move to their own line and grow with the text, so nothing is shrunk or cut off.
private struct AppearanceRow: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var type
    private var swatches: some View {
        HStack(spacing: 6) {
            ForEach([ThemeMode.light, .dark, .system], id: \.self) { t in
                Swatch(mode: t, on: app.theme == t) { withAnimation(.snappy) { app.theme = t } }
                    .frame(width: type.isAccessibilitySize ? nil : 58)
                    .frame(maxWidth: type.isAccessibilitySize ? .infinity : nil)
            }
        }
    }
    private var label: some View {
        HStack(spacing: 14) {
            IconTile(symbol: "circle.lefthalf.filled", color: Crayon.lilac, size: 30, round: true)
                .frame(width: 44, height: 44, alignment: .center)
            Text(L10n.t("外观", "Theme")).font(.subheadline.weight(.semibold))
        }
    }
    var body: some View {
        if type.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { label; swatches }
        } else {
            HStack(spacing: 10) { label; Spacer(minLength: 4); swatches }
        }
    }
}
