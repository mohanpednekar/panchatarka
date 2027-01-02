// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "PanchaPlay",
    platforms: [.iOS(.v17)],
    dependencies: [.package(url: "https://github.com/Mohan-Pednekar-Studio/puzzlecore.git", revision: "eaee8d111b322d4e0e63c318075edf1d2ac93ba7")],
    targets: [
        .target(name: "PanchaPlay", dependencies: [.product(name: "PuzzleMechanics", package: "puzzlecore")],
                path: "ios/PanchaTarka", exclude: ["PanchaTarkaApp.swift", "PracticeHubView.swift", "DailyNativeViews.swift", "DailyBoardRenderers.swift", "HuntPracticeView.swift", "MeruPracticeView.swift", "LoopPracticeView.swift", "KnightPracticeView.swift", "RelayPracticeView.swift", "MillPracticeView.swift", "LeapPracticeView.swift", "PracticeShell.swift", "TigerTrapPracticeView.swift", "SeedCapturePracticeView.swift", "RingMazePracticeView.swift", "PanchaUI.swift", "PanchaPad.swift", "PanchaLaunchView.swift", "PanchaAds.swift", "PanchaFeel.swift", "PanchaClock.swift", "PanchaHintTool.swift", "PanchaReminders.swift", "RemoveAds.swift", "DailyGardenViews.swift", "FriendCenter.swift", "FriendViews.swift", "PanchaTarka.entitlements", "Assets.xcassets"],
                sources: ["HintBank.swift", "DailyGarden.swift", "DailyReminder.swift", "PracticeHint.swift", "MeruPracticeState.swift", "PanchaNotes.swift", "PracticeClock.swift", "NativePublicProfile.swift", "PracticeCatalog.swift", "PracticeGridMetrics.swift", "PanchaLaunchTiming.swift", "LocalDaily.swift", "LocalDailyPersistence.swift", "LocalDailyFileStore.swift", "LocalDailyCoordinator.swift", "LocalDailyBoardAdapter.swift", "LocalDailyPresentation.swift", "MagicSquareSession.swift", "PandiagonalSession.swift", "SquarePractice.swift", "PortableSquarePractice.swift", "PortableCataloguePractice.swift", "HuntPracticeState.swift", "LoopPracticeState.swift", "KnightPracticeState.swift", "RelayPracticeState.swift", "MillPracticeState.swift", "LeapPracticeState.swift", "PracticeGame.swift", "TigerTrapPracticeState.swift", "SeedCapturePracticeState.swift", "RingMazePracticeState.swift", "SocialReadFence.swift", "FriendChallenge.swift"]),
        .testTarget(name: "PanchaPlayTests", dependencies: ["PanchaPlay"])
    ]
)
