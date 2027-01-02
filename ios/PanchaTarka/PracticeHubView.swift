import SwiftUI
import UIKit

/// Separate daily and practice routes share navigation and visual language,
/// never storage. Daily coordinator remains local-only.
@MainActor struct PracticeHubView: View {
    private enum HubTab: Hashable { case today, explore, collection }
    @State private var tab: HubTab = .today
    @State private var path = NavigationPath()
    @StateObject private var dailyModel = DailyHubModel()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var typeSize

    // The dynamic native accessory can be hidden reliably from pushed routes
    // and other tabs on iOS 26.1+. Keep the page control at 26.0, in iPad's
    // adaptable sidebar, and when accessibility text needs unconstrained height.
    private var usesDailyDifficultyAccessory: Bool {
        if #available(iOS 26.1, *) {
            return UIDevice.current.userInterfaceIdiom == .phone && !typeSize.isAccessibilitySize
        }
        return false
    }

    var body: some View {
        PanchaLaunchContainer(ready: dailyModel.initialRefreshFinished) { hub }
            .panchaFriends()
            .modifier(PanchaReminderSync(model: dailyModel))
    }

    private var hub: some View {
        NavigationStack(path: $path) {
            nativeTabs
                .tint(PanchaPalette(scheme).accent)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: LocalDailySlot.self) { slot in
                    DailyBoardScreen(slot: slot, model: dailyModel)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar(.visible, for: .navigationBar)
                        .toolbar(.hidden, for: .tabBar)
                }
                .navigationDestination(for: PracticeFamily.self) { family in
                    PracticeDestination(family: family)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar(.visible, for: .navigationBar)
                        .toolbar(.hidden, for: .tabBar)
                }
                .navigationDestination(for: PanchaSettingsRoute.self) { _ in
                    PanchaSettingsView()
                        .toolbar(.visible, for: .navigationBar)
                        .toolbar(.hidden, for: .tabBar)
                }
        }
        .panchaNavigationTheme()
    }

    // The heritage palette belongs to these original vector assets, not
    // the tab bar. Increased contrast retains the existing tintable glyphs.
    // SwiftUI observes the system contrast and selection through environment/state.
    private func navIcon(_ name: String, selected: Bool) -> Image {
        if contrast == .increased { return Image(name).renderingMode(.template) }
        return Image(name + (selected ? "ColorSelected" : "Color")).renderingMode(.original)
    }

    /// All supported iOS/iPadOS versions use the native tab and adaptive
    /// sidebar APIs; the system owns selection, accessibility and chrome.
    @ViewBuilder private var nativeTabs: some View {
        TabView(selection: $tab) {
            Tab(value: HubTab.today) {
                DailyTodayView(model: dailyModel, showCollection: { tab = .collection },
                               showsPageDifficulty: !usesDailyDifficultyAccessory)
            } label: {
                Label {
                    Text("Today")
                } icon: {
                    navIcon("NavToday", selected: tab == .today)
                }
            }
            Tab(value: HubTab.explore) {
                ExplorePracticeView()
            } label: {
                Label {
                    Text("Explore")
                } icon: {
                    navIcon("NavExplore", selected: tab == .explore)
                }
            }
            Tab(value: HubTab.collection) {
                CollectionPracticeView()
            } label: {
                Label {
                    Text("Collection")
                } icon: {
                    navIcon("NavCollection", selected: tab == .collection)
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .modifier(DailyDifficultyAccessoryModifier(
            model: dailyModel,
            enabled: usesDailyDifficultyAccessory && tab == .today && path.isEmpty
        ))
    }
}

/// The public product presents real local practice directly. It uses the
/// same titled collection, family routes, existing boards and durable saves
/// as Internal Dev without creating a daily model or route.
@MainActor struct PublicPracticeHubView: View {
    private let admitted = NativePublicProfile.isAdmitted(bundle: .main)

    var body: some View {
        PanchaLaunchContainer(ready: true) { hub }
    }

    private var hub: some View {
        NavigationStack {
            if admitted {
                CollectionPracticeView()
                    .environment(\.panchaLaunchLanding, true)
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationDestination(for: PracticeFamily.self) { family in
                        PracticeDestination(family: family)
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar(.visible, for: .navigationBar)
                    }
                    .navigationDestination(for: PanchaSettingsRoute.self) { _ in
                        PanchaSettingsView()
                            .toolbar(.visible, for: .navigationBar)
                    }
            } else {
                PracticePage {
                    VStack(spacing: 14) {
                        PanchaBrandTitle().environment(\.panchaLaunchLanding, true)
                        Text("Unable to open this version.")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text("Please update the app.")
                            .font(.subheadline)
                    }
                    .multilineTextAlignment(.center)
                }
            }
        }
        .panchaNavigationTheme()
    }
}

private struct PracticeDestination: View {
    let family: PracticeFamily
    var body: some View {
        // One typed route per already-available family. Existing practice
        // views own their state, replay, difficulty, confirmation and saving.
        switch family {
        case .magic: SquarePracticeView(family: .magic)
        case .pandiagonal: SquarePracticeView(family: .pandiagonal)
        case .hunt: PracticePage(adapts: true) { HuntPracticeView() }
        case .loop: PracticePage(adapts: true) { LoopPracticeView() }
        case .knight: PracticePage(adapts: true) { KnightPracticeView() }
        case .relay: PracticePage(adapts: true) { RelayPracticeView() }
        case .mill: PracticePage(adapts: true) { MillPracticeView() }
        case .meru: PracticePage(adapts: true) { MeruPracticeView() }
        case .pretwa: PracticePage(adapts: true) { LeapPracticeView(kind: .pretwa) }
        case .dashGuti: PracticePage(adapts: true) { LeapPracticeView(kind: .dashGuti) }
        case .terhuchu: PracticePage(adapts: true) { LeapPracticeView(kind: .terhuchu) }
        case .baghBandi: PracticePage(adapts: true) { TigerTrapPracticeView() }
        case .vaiLungThlan: PracticePage(adapts: true) { SeedCapturePracticeView() }
        case .chakravyuha: PracticePage(adapts: true) { RingMazePracticeView() }
        }
    }
}

struct PanchaPalette {
    let scheme: ColorScheme
    init(_ scheme: ColorScheme) { self.scheme = scheme }
    var dark: Bool { scheme == .dark }
    var surface: Color { dark ? Color(red: 0.06, green: 0.12, blue: 0.10) : Color(red: 0.98, green: 0.95, blue: 0.89) }
    var ink: Color { dark ? Color(red: 0.98, green: 0.94, blue: 0.84) : Color(red: 0.10, green: 0.26, blue: 0.21) }
    var muted: Color { ink.opacity(0.80) }
    var accent: Color { dark ? Color(red: 0.94, green: 0.75, blue: 0.40) : Color(red: 0.15, green: 0.37, blue: 0.29) }
    var gold: Color { dark ? Color(red: 0.95, green: 0.75, blue: 0.40) : Color(red: 0.52, green: 0.31, blue: 0.09) }
    var tint: Color { dark ? Color(red: 0.12, green: 0.23, blue: 0.19) : Color(red: 0.89, green: 0.92, blue: 0.83) }
    var line: Color { ink.opacity(0.22) }
    var alert: Color { dark ? .orange : Color(red: 0.68, green: 0.33, blue: 0.21) }
}

private struct PanchaViewportHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    /// Usable vertical content budget of an opted-in scroll page, excluding
    /// its own padding. This is not the device's full screen or window height.
    var panchaViewportHeight: CGFloat {
        get { self[PanchaViewportHeightKey.self] }
        set { self[PanchaViewportHeightKey.self] = newValue }
    }
}

/// A consistent board/screen container, not a panel around the whole game.
struct PracticePage<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let content: () -> Content
    private let verticalPadding: CGFloat

    private let adapts: Bool
    private let measuresViewport: Bool
    @State private var size = CGSize.zero
    @Environment(\.dynamicTypeSize) private var typeSize

    init(verticalPadding: CGFloat = PanchaDesign.pageVertical, adapts: Bool = false, measuresViewport: Bool = false,
         @ViewBuilder content: @escaping () -> Content) {
        self.verticalPadding = verticalPadding
        self.adapts = adapts
        self.measuresViewport = measuresViewport
        self.content = content
    }

    var body: some View {
        let palette = PanchaPalette(scheme)
        let window = adapts ? PanchaWindowLayout(width: size.width, height: size.height,
                                                 accessibilityText: typeSize.isAccessibilitySize) : .phone
        Group {
            if measuresViewport {
                // A normal, non-ignoring GeometryReader receives the actual
                // page proposal, including the native tab accessory's safe
                // area. Do not subtract safe area insets a second time.
                GeometryReader { viewport in
                    scrollPage(window: window, viewportHeight: viewport.size.height)
                }
            } else {
                scrollPage(window: window, viewportHeight: 0)
            }
        }
        // Measured past the safe areas: the window itself, so opening the
        // keyboard does not turn a portrait page into a landscape one.
        .background {
            Color.clear
                .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                .ignoresSafeArea()
        }
        .background(palette.surface.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
    }

    private func scrollPage(window: PanchaWindowLayout, viewportHeight: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                content()
                    .environment(\.panchaScroll, proxy)
                    .environment(\.panchaViewportHeight, max(0, viewportHeight - 2 * verticalPadding))
                    .padding(.horizontal, PanchaDesign.pageInset)
                    .padding(.vertical, verticalPadding)
                    .environment(\.panchaWindow, window)
                    .frame(maxWidth: window.pageWidth)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct HubHeading: View {
    let title: String
    let subtitle: String
    var body: some View { PanchaHubHeader(title: title, subtitle: subtitle) }
}

private struct TodayPracticeView: View {
    let showCollection: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
    private var palette: PanchaPalette { PanchaPalette(scheme) }

    var body: some View {
        PracticePage {
            VStack(alignment: .leading, spacing: 18) {
                HubHeading(title: "Practice today", subtitle: "Five places to start. Choose any puzzle.")
                if typeSize.isAccessibilitySize {
                    practiceList
                } else {
                    ViewThatFits(in: .horizontal) {
                        banyan.frame(minWidth: 340)
                        practiceList
                    }
                }
                Button(action: showCollection) {
                    HStack {
                        Label("All puzzles", systemImage: "books.vertical")
                            .font(.headline)
                        Spacer(minLength: 6)
                        Text("\(PracticeFamily.available.count)").font(.subheadline.monospacedDigit())
                        Image(systemName: "chevron.right").font(.caption.weight(.bold))
                    }
                    .padding(12)
                    .frame(minHeight: 52)
                    .panchaCardSurface()
                }
                .buttonStyle(PanchaPressStyle())
                .accessibilityLabel("All \(PracticeFamily.available.count) puzzles")
            }
        }
    }

    private var practiceList: some View {
        // Equivalent access in compact widths and accessibility text sizes.
        VStack(spacing: 10) {
            ForEach(PracticeFamily.featured) { family in
                FamilyRow(family: family)
            }
        }
    }

    private var banyan: some View {
        VStack(spacing: 15) {
            practiceLeaf(PracticeFamily.featured[0])
            HStack(alignment: .top, spacing: 58) {
                practiceLeaf(PracticeFamily.featured[1])
                practiceLeaf(PracticeFamily.featured[2])
            }
            HStack(alignment: .top, spacing: 62) {
                practiceLeaf(PracticeFamily.featured[3])
                practiceLeaf(PracticeFamily.featured[4])
            }
            Text("Local practice").font(.caption.weight(.semibold))
                .foregroundStyle(palette.gold)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(palette.surface, in: Capsule())
                .padding(.bottom, 12)
        }
        .padding(.top, 16)
        .background { BanyanArtwork(palette: palette).accessibilityHidden(true) }
    }

    private func practiceLeaf(_ family: PracticeFamily) -> some View {
        NavigationLink(value: family) {
            VStack(spacing: 6) {
                Image(systemName: family.symbol)
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(palette.ink)
                    .frame(width: 76, height: 58)
                    .background(palette.surface, in: BanyanLeaf())
                    .overlay { BanyanLeaf().strokeBorder(palette.accent, lineWidth: 1.5) }
                Text(family.name)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 4)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 7))
            }
            .frame(maxWidth: 152, minHeight: 44)
        }
        .buttonStyle(PanchaPressStyle())
        .accessibilityLabel(family.name + ", " + family.description)
        .accessibilityHint("Opens local practice")
    }
}

private struct ExplorePracticeView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale
    @State private var query = ""
    private var palette: PanchaPalette { PanchaPalette(scheme) }

    var body: some View {
        let matches = Set(PracticeFamily.matching(query, locale: locale))
        let trails = PracticeTrail.allCases.filter { trail in
            trail.families.contains { matches.contains($0) }
        }
        PracticePage(adapts: true) {
            VStack(alignment: .leading, spacing: 12) {
                HubHeading(title: "Explore", subtitle: "Discover India’s puzzle traditions")
                FamilySearchField(query: $query).frame(maxWidth: 520)
                if trails.isEmpty {
                    Text("No matching puzzles").font(.headline)
                } else {
                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(trails) { trail in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(trail.name)
                                    .font(PanchaDesign.sectionHeadingFont)
                                    .foregroundStyle(palette.gold)
                                    .accessibilityAddTraits(.isHeader)
                                PanchaColumns {
                                    ForEach(trail.families.filter { matches.contains($0) }) { family in
                                        FamilyRow(family: family)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct CollectionPracticeView: View {
    @Environment(\.locale) private var locale
    @State private var query = ""

    var body: some View {
        let matches = PracticeFamily.matching(query, locale: locale)
        let subtitle = matches.count == 1 ? "1 playable puzzle family" : "\(matches.count) playable puzzle families"
        PracticePage(adapts: true) {
            VStack(alignment: .leading, spacing: 12) {
                HubHeading(title: "The collection", subtitle: subtitle)
                FamilySearchField(query: $query).frame(maxWidth: 520)
                FriendsEntryRow().frame(maxWidth: 520)
                if matches.isEmpty {
                    Text("No matching puzzles").font(.headline)
                } else {
                    VStack(spacing: 10) {
                        PanchaColumns {
                            ForEach(matches) { family in
                                FamilyRow(family: family)
                            }
                        }
                    }
                }
                PanchaRemoveAdsRow().frame(maxWidth: 520)
            }
        }
    }
}

/// Inline search stays visible even in the existing hidden-navigation-bar hub.
private struct FamilySearchField: View {
    @Binding var query: String
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused: Bool

    var body: some View {
        let palette = PanchaPalette(scheme)
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(palette.muted)
                .accessibilityHidden(true)
            TextField("Search puzzles", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
                .onSubmit { focused = false }
                .accessibilityLabel("Search puzzles")
                .frame(minHeight: 44)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(palette.muted)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .panchaCardSurface(compact: true)
    }
}

private struct FamilyRow: View {
    let family: PracticeFamily
    @Environment(\.colorScheme) private var scheme
    private var palette: PanchaPalette { PanchaPalette(scheme) }

    var body: some View {
        NavigationLink(value: family) {
            PanchaCardRowLayout(symbol: family.symbol) { names } accessory: { chevron }
        }
        .buttonStyle(PanchaPressStyle())
        .accessibilityLabel(family.name + ", " + family.description + ", " + family.regionalName)
        .accessibilityHint("Opens local practice")
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(family.name).font(.headline)
            Text(family.description).font(.subheadline).foregroundStyle(palette.muted)
            Text(family.regionalName).font(.subheadline).foregroundStyle(palette.gold)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .layoutPriority(1)
    }

    private var chevron: some View {
        Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
            .foregroundStyle(palette.muted)
            .accessibilityHidden(true)
    }
}

struct BanyanLeaf: InsettableShape {
    var insetAmount: CGFloat = 0
    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY),
                       control: CGPoint(x: r.midX, y: r.minY - r.height * 0.15))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY),
                       control: CGPoint(x: r.midX, y: r.maxY + r.height * 0.15))
        p.closeSubpath()
        return p
    }
    func inset(by amount: CGFloat) -> Self {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

/// Static decorative vector; no gestures, animation, or inaccessible hit zones.
struct BanyanArtwork: View {
    let palette: PanchaPalette

    var body: some View {
        Canvas { context, size in
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * size.width, y: y * size.height)
            }
            let canopy = palette.dark ? Color(red: 0.17, green: 0.29, blue: 0.22) : Color(red: 0.81, green: 0.86, blue: 0.69)
            let undergrowth = palette.dark ? Color(red: 0.23, green: 0.37, blue: 0.27) : Color(red: 0.73, green: 0.80, blue: 0.59)
            let wood = palette.dark ? Color(red: 0.58, green: 0.42, blue: 0.27) : Color(red: 0.56, green: 0.41, blue: 0.25)
            let crowns: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (0.26, 0.04, 0.48, 0.29), (0.02, 0.22, 0.40, 0.36),
                (0.58, 0.22, 0.40, 0.36), (0.03, 0.44, 0.40, 0.37),
                (0.57, 0.44, 0.40, 0.37), (0.25, 0.23, 0.50, 0.51)
            ]
            for (x, y, w, h) in crowns {
                let bounds = CGRect(x: x * size.width, y: y * size.height,
                                    width: w * size.width, height: h * size.height)
                context.fill(Path(ellipseIn: bounds), with: .color(canopy))
                context.fill(Path(ellipseIn: bounds.insetBy(dx: bounds.width * 0.12, dy: bounds.height * 0.12)), with: .color(undergrowth))
            }

            func branch(_ start: CGPoint, _ end: CGPoint, _ first: CGPoint, _ second: CGPoint, width: CGFloat) -> Path {
                var path = Path()
                path.move(to: start)
                path.addCurve(to: end, control1: first, control2: second)
                return path.strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }

            let branches = [
                branch(point(0.50, 0.92), point(0.50, 0.13), point(0.49, 0.66), point(0.45, 0.34), width: 22),
                branch(point(0.50, 0.55), point(0.20, 0.40), point(0.33, 0.52), point(0.23, 0.45), width: 12),
                branch(point(0.50, 0.55), point(0.80, 0.40), point(0.65, 0.52), point(0.78, 0.45), width: 12),
                branch(point(0.50, 0.74), point(0.20, 0.68), point(0.37, 0.76), point(0.23, 0.70), width: 10),
                branch(point(0.50, 0.74), point(0.80, 0.68), point(0.65, 0.75), point(0.78, 0.70), width: 10)
            ]
            for path in branches { context.fill(path, with: .color(wood)) }

            // A mature banyan's aerial roots and buttressed base.
            let roots: [CGFloat] = [0.12, 0.27, 0.73, 0.88]
            for x in roots {
                let root = branch(point(x, 0.62), point(x, 0.93), point(x + 0.015, 0.76), point(x - 0.015, 0.85), width: 1.5)
                context.fill(root, with: .color(wood.opacity(0.70)))
                let base = branch(point(0.50, 0.88), point(x, 0.97), point(0.50, 0.94), point(x, 0.92), width: 3)
                context.fill(base, with: .color(wood))
            }
        }
    }
}
