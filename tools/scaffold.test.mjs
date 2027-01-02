import { readFileSync } from 'node:fs';
import assert from 'node:assert/strict';
import test from 'node:test';
const read = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8');
const product = JSON.parse(read('config/product.json'));
test('Worldwide India-focused product has its own namespaces', () => {
  assert.equal(product.id, 'panchatarka');
  assert.equal(product.availability, 'worldwide');
  assert.equal(product.dailyPuzzleCount, 5);
  assert.equal(product.saveNamespace, product.id);
  assert.deepEqual(product.platforms, ['ios', 'android']);
  assert.match(read('ios/project.yml'), new RegExp(product.bundleIdentifier.replaceAll('.', '\\.')));
  assert.match(read('android/app/build.gradle.kts'), new RegExp(product.bundleIdentifier.replaceAll('.', '\\.')));
});
test('Neutral engine URL and immutable revision are identical across every consumer platform', () => {
  const canonical = 'https://github.com/Mohan-Pednekar-Studio/puzzlecore';
  const gitURL = canonical + '.git';
  const manifest = read('Package.swift');
  const project = read('ios/project.yml');
  const proof = read('.github/workflows/android-consumer-proof.yml');
  assert.equal(product.engine.repository, canonical);
  assert.equal(manifest.match(/\.package\(url: "([^"\n]+)", revision: "([0-9a-f]{40})"\)/)?.[1], gitURL);
  assert.equal(manifest.match(/\.package\(url: "([^"\n]+)", revision: "([0-9a-f]{40})"\)/)?.[2], product.engine.revision);
  assert.ok(project.includes('    url: ' + gitURL + '\n    revision: ' + product.engine.revision));
  assert.equal(proof.match(/\n\s+(https:\/\/[^\s]+) "\$ENGINE_PIN"/)?.[1], gitURL);
  // Every platform must build the very same reviewed engine revision.
  const androidPin = 'eaee8d111b322d4e0e63c318075edf1d2ac93ba7';
  assert.equal(product.engine.revision, androidPin);
  assert.equal(proof.match(/\n\s+ENGINE_PIN: ([0-9a-f]{40})\n/)?.[1], androidPin);
  assert.equal(read('android/app/build.gradle.kts').match(/val enginePin = "([0-9a-f]{40})"/)?.[1], androidPin);
  for (const path of ['android/tools/check-consumer-apk.py','android/tools/stage-engine.py',
    'android/tools/prepare-engine.sh','android/tools/host-smoke.sh',
    'android/tools/host-graph-session-smoke.sh','android/tools/host-extra-practice-smoke.sh']) {
    assert.ok(read(path).includes(androidPin), path + ' must select the reviewed Android revision');
    assert.ok(!read(path).includes('56729799fb00bf53ff949048e2025bbd85188393') && !read(path).includes('2d57a58674b23427e011138370e71fe81d6742f8'), path + ' must not fall back to either historic revision');
  }
  assert.match(read('android/tools/check-consumer-apk.py'), /practice_wire_v2_handle/);
  assert.match(read('android/tools/check-consumer-apk.py'), /PuzzleMechanicsNative_handlePracticeV2/);
  assert.ok(read('android/README.md').includes(androidPin));
  assert.ok(read('README.md').includes('](' + canonical + ')'));
  assert.ok(read('android/README.md').includes('`' + new URL(canonical).pathname.slice(1) + '`'));
});
test('Unreleased iOS practice pins only the reviewed shared mechanics package', () => {
  assert.match(product.engine.revision, /^[0-9a-f]{40}$/);
  assert.equal(product.engine.status, 'ios-practice-pinned');
  assert.ok(read('ios/project.yml').includes('revision: '+product.engine.revision));
  assert.ok(read('Package.swift').includes('revision: "'+product.engine.revision+'"'));
  assert.match(read('ios/project.yml'), /product: PuzzleMechanics/);
  assert.ok(Object.values(product.release).every(value => value === false));
  assert.equal(product.crossPromotion.enabled, false);
  assert.equal(product.crossPromotion.optInNavigation, true);
  assert.equal(product.crossPromotion.sisterProduct, 'puzzall');
  assert.doesNotMatch(read('android/app/src/main/AndroidManifest.xml'), /uses-permission|provider/);
});
test('first signed shell has an opaque full-size icon',()=>{
  const icon=readFileSync(new URL('../ios/PanchaTarka/Assets.xcassets/AppIcon.appiconset/AppIcon.png',import.meta.url));
  assert.equal(icon.subarray(0,8).toString('hex'),'89504e470d0a1a0a');
  assert.equal(icon.readUInt32BE(16),1024);
  assert.equal(icon.readUInt32BE(20),1024);
  assert.equal(icon[25],2);
  assert.match(read('ios/project.yml'), /ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon/);
});
test('first internal archive is only centrally admitted, exact, latest-green and non-public',()=>{
  const source=read('.github/workflows/testflight.yml');
  assert.match(source,/on:\s+workflow_dispatch:/);
  assert.doesNotMatch(source,/^  (?:push|schedule|pull_request):/m);
  for(const fence of ['mohanpednekar/panchatarka|Mohan-Pednekar-Studio/panchatarka','test "$GITHUB_REPOSITORY_ID" = \'1516889559\'','test "$INTERNAL_ONLY" = true','node tools/check-admitted-scaffold.mjs','final-dev-recheck: true','internal-only: true','pinned-sha: ${{ inputs.expected_sha }}','central-queue-id: ${{ inputs.queue_id }}','admitted-attempt: ${{ needs.admission.outputs.attempt }}'])assert.ok(source.includes(fence),fence);
  assert.doesNotMatch(source,/nightly-group:|submit-for-review|external-testing/);
  assert.match(source,/ios-testflight\.yml@[0-9a-f]{40}/,'Require exact shared workflow before marking this source ready');
});

test('internal iOS practice is accessible and has genuine engine generation', () => {
  const source = read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const game = read('ios/PanchaTarka/MagicSquareSession.swift');
  assert.ok(source.includes('Local practice'));
  assert.ok(source.includes('Practice today'));
  assert.ok(source.includes('Bhadra Ganita'));
  assert.ok(source.includes('भद्रगणित'));
  assert.ok(source.includes('Sarvatobhadra'));
  assert.ok(source.includes('सर्वतोभद्र'));
  assert.ok(source.includes('Pandiagonal Magic Square'));
  assert.ok(source.includes('Show a wrapping diagonal'));
  const other = read('ios/PanchaTarka/PandiagonalSession.swift');
  const square = read('ios/PanchaTarka/SquarePractice.swift');
  assert.ok(other.includes('PandiagonalPracticeGenerator.generate'));
  assert.ok(other.includes('PandiagonalPracticeGenerator.replay'));
  assert.ok(square.includes('panchatarka.practice.magic-square.v2'));
  assert.ok(other.includes('panchatarka.practice.pandiagonal.v1'));
  assert.ok(source.includes('ScrollView {'));
  assert.ok(source.includes('.accessibilityAddTraits(.isHeader)'));
  assert.ok(source.includes('confirmationDialog'));
  assert.ok(game.includes('CalibratedPuzzleGenerator.generate'));
  assert.ok(game.includes('CalibratedPuzzleGenerator.replay'));
  assert.ok(game.includes('Rules.conflicts'));
  assert.doesNotMatch(source, /UIScreen\.main|\.lineLimit\(1\)|\.minimumScaleFactor\(/);
  assert.match(read('.github/workflows/ci.yml'), /engine-practice:\s*\n\s*runs-on: ubuntu-latest/);
});

test('iPad multitasking archive has a real launch screen and all four orientations', () => {
  const spec = read('ios/project.yml');
  // These are XcodeGen Info.plist properties, not ineffective character
  // strings in an INFOPLIST_KEY setting, and neither iPad nor multitasking
  // is disabled to evade Apple's archive requirements.
  assert.match(spec, /    info:\n      path: PanchaTarka\/Info\.plist\n      properties:/);
  assert.match(spec, /        UILaunchScreen:\n          UIColorName: LaunchBackground\n/);
  assert.match(spec, /        UIRequiresFullScreen: false\n/);
  const iPad = spec.match(/^        UISupportedInterfaceOrientations~ipad:\n((?:          - UIInterfaceOrientation\w+\n)+)/m);
  assert.ok(iPad, 'Explicit iPad orientation array');
  assert.deepEqual(iPad[1].trim().split('\n').map(line => line.trim().slice(2)), [
    'UIInterfaceOrientationPortrait', 'UIInterfaceOrientationPortraitUpsideDown',
    'UIInterfaceOrientationLandscapeLeft', 'UIInterfaceOrientationLandscapeRight',
  ]);
  assert.match(spec, /        TARGETED_DEVICE_FAMILY: "1,2"/);
  assert.match(spec, /        CFBundleShortVersionString: \$\(MARKETING_VERSION\)/);
  assert.match(spec, /        CFBundleVersion: \$\(CURRENT_PROJECT_VERSION\)/);
  assert.match(spec, /        ITSAppUsesNonExemptEncryption: false/);
  assert.doesNotMatch(spec, /GENERATE_INFOPLIST_FILE: YES|INFOPLIST_KEY_UILaunchScreen/);
  const colour = JSON.parse(read('ios/PanchaTarka/Assets.xcassets/LaunchBackground.colorset/Contents.json'));
  assert.equal(colour.colors.length, 2);
  assert.ok(colour.colors.every(entry => entry.idiom === 'universal' &&
    entry.color.components.alpha === '1.000'));
  assert.deepEqual(colour.colors[1].appearances, [{appearance:'luminosity',value:'dark'}]);
});

test('PanchaTarka has distinct dual-script artwork and accessible compact title', () => {
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  assert.match(app,/PanchaBrandTitle\(\)/);
  assert.match(app,/accessibilityLabel\("PanchaTarka, पंचतर्क"\)/);
  assert.match(app,/ViewThatFits\(in: \.horizontal\)/);
  assert.match(app,/Image\("BrandWordmarkRoman"\)/);
  assert.match(app,/Image\("BrandWordmarkDevanagari"\)/);
  const paths=svg=>[...svg.matchAll(/<path\b[^>]*\bd="([^"]+)"/g)].map(m=>m[1]);
  for (const [layer,name,w,h] of [['roman','Roman',1044,250],['devanagari','Devanagari',547,197]]) {
    const dark=read('ios/Brand/wordmark-'+layer+'-dark.svg');
    const light=read('ios/Brand/wordmark-'+layer+'-light.svg');
    assert.doesNotMatch(dark+light,/<(?:image|text|script|foreignObject)\b|data:image/i);
    assert.deepEqual(paths(dark),paths(light));
    assert.ok(paths(dark).length>1);
    const dir='ios/PanchaTarka/Assets.xcassets/BrandWordmark'+name+'.imageset/';
    const contents=JSON.parse(read(dir+'Contents.json'));
    assert.deepEqual(contents.images[1].appearances,[{appearance:'luminosity',value:'dark'}]);
    for(const file of ['Light.png','Dark.png']){
      const png=readFileSync(new URL('../'+dir+file,import.meta.url));
      assert.equal(png.subarray(0,8).toString('hex'),'89504e470d0a1a0a');
      assert.equal(png.readUInt32BE(16),w);
      assert.equal(png.readUInt32BE(20),h);
      assert.equal(png[25],6);
    }
  }
});

test('Aadu Puli Attam practice uses the reviewed neutral tactical engine and isolated replay',()=>{
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const hunt=read('ios/PanchaTarka/HuntPracticeView.swift');
  const state=read('ios/PanchaTarka/HuntPracticeState.swift');
  assert.ok(app.includes('Aadu Puli Attam'));
  assert.ok(app.includes('ஆடு புலி ஆட்டம்'));
  assert.match(app,/HuntPracticeView\(\)/);
  assert.match(hunt,/HuntPracticeGenerator\.links/);
  assert.match(hunt,/Legal destinations/);
  assert.match(hunt,/Select tiger/);
  assert.match(hunt,/confirmationDialog/);
  assert.match(hunt,/onDisappear \{ generation=UUID\(\) \}/);
  assert.match(state,/panchatarka\.practice\.hunt\.v1/);
  assert.match(state,/HuntPracticeGenerator\.replay/);
  assert.match(state,/session\.play\(from: from, to: to\)/);
  assert.match(read('Package.swift'),/"HuntPracticeState.swift"/);
  assert.match(read('docs/puzzle-difficulty-matrix.md'),/Aadu Puli Attam.*✓ \| ✓ \| ✓ \| — \| —/);
})

test('Kolam-inspired practice uses actual loop rule validation and an isolated durable snapshot',()=>{
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const loop=read('ios/PanchaTarka/LoopPracticeView.swift');
  const state=read('ios/PanchaTarka/LoopPracticeState.swift');
  assert.ok(app.includes('Pulli Kolam'));
  assert.ok(app.includes('புள்ளிக் கோலம்'));
  assert.match(app,/LoopPracticeView\(\)/);
  assert.match(loop,/LoopPracticeGenerator\.edges/);
  assert.match(loop,/SolvedLoop\(points:vertices/);
  assert.match(loop,/accessibilityReduceMotion/);
  assert.match(loop,/frame\(width:44,height:44\)/);
  assert.match(loop,/onDisappear \{ generation=UUID\(\) \}/);
  assert.match(state,/panchatarka\.practice\.single-loop\.v1/);
  assert.match(state,/LoopPracticeGenerator\.replay/);
  assert.match(state,/puzzle\.isSolved\(links\)/);
  assert.match(state,/puzzle\.boundary\(links\)/);
  assert.match(read('Package.swift'),/"LoopPracticeState.swift"/);
  assert.match(read('docs/puzzle-difficulty-matrix.md'),/Pulli Kolam-inspired single-loop.*✓ \| ✓ \| — \| — \| —/);
})

test('Turagapada practice uses calibrated accepted-seed replay, independent state and full-size controls',()=>{
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const view=read('ios/PanchaTarka/KnightPracticeView.swift');
  const state=read('ios/PanchaTarka/KnightPracticeState.swift');
  assert.ok(app.includes('Turagapada'));
  assert.ok(app.includes('तुरगपद'));
  assert.match(app,/KnightPracticeView\(\)/);
  assert.match(view,/Select number/);
  assert.match(view,/Select square/);
  assert.match(view,/PanchaNumberPad\(/);
  assert.match(view,/onDisappear\{generation=UUID\(\)\}/);
  assert.match(state,/panchatarka\.practice\.knights-tour\.v1/);
  assert.match(state,/CalibratedPuzzleGenerator\.generate/);
  assert.match(state,/CalibratedPuzzleGenerator\.replay/);
  assert.match(state,/\[\.beginner,\.easy,\.medium,\.hard\]/);
  assert.match(read('Package.swift'),/"KnightPracticeState.swift"/);
  assert.match(read('docs/puzzle-difficulty-matrix.md'),/Turagapada.*✓ \| ✓ \| ✓ \| ✓ \| —/);
})

test('Pallanguzhi-inspired local practice is separately selectable and replayable',()=>{
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const view=read('ios/PanchaTarka/RelayPracticeView.swift');
  const state=read('ios/PanchaTarka/RelayPracticeState.swift');
  assert.ok(app.includes('Pallanguzhi'));
  assert.ok(app.includes('பல்லாங்குழி'));
  assert.match(app,/RelayPracticeView\(\)/);
  assert.match(view,/Select pit/);
  assert.match(view,/accessibilityReduceMotion/);
  assert.match(view,/confirmationDialog/);
  assert.match(state,/panchatarka\.practice\.relay-sowing\.v1/);
  assert.match(state,/RelaySowingPracticeGenerator\.replay/);
  assert.match(read('Package.swift'),/"RelayPracticeState.swift"/);
  assert.match(read('docs/puzzle-difficulty-matrix.md'),/Pallanguzhi-inspired relay sowing.*✓ \| ✓ \| ✓ \| — \| —/);
});

test('Navakankari placement tactics use independent deterministic replay and real board lines',()=>{
  const app=read('ios/PanchaTarka/PanchaTarkaApp.swift') + read('ios/PanchaTarka/PracticeHubView.swift') + read('ios/PanchaTarka/PracticeCatalog.swift');
  const view=read('ios/PanchaTarka/MillPracticeView.swift');
  const state=read('ios/PanchaTarka/MillPracticeState.swift');
  assert.ok(app.includes('Navakankari'));
  assert.ok(app.includes('ಸಾಲು ಮನೆ ಆಟ'));
  assert.match(app,/MillPracticeView\(\)/);
  assert.match(view,/MillPlacementGenerator\.lines/);
  assert.match(view,/Select intersection/);
  assert.match(view,/accessibilityReduceMotion/);
  assert.match(view,/confirmationDialog/);
  assert.match(state,/panchatarka\.practice\.mill-placement\.v1/);
  assert.match(state,/MillPlacementGenerator\.replay/);
  assert.match(read('Package.swift'),/"MillPracticeState.swift"/);
  assert.match(read('docs/puzzle-difficulty-matrix.md'),/Navakankari placement tactics.*✓ \| ✓ \| ✓ \| — \| —/);
});


test('native navigation exposes every engine-backed family and does not claim a daily service', () => {
  const root = read('ios/PanchaTarka/PanchaTarkaApp.swift');
  const hub = read('ios/PanchaTarka/PracticeHubView.swift');
  const catalog = read('ios/PanchaTarka/PracticeCatalog.swift');
  assert.match(root, /#else\s+PracticeHubView\(\)\s+#endif/);
  for (const [family,view] of [['magic','SquarePracticeView(family: .magic)'], ['pandiagonal','SquarePracticeView(family: .pandiagonal)'], ['hunt','HuntPracticeView()'], ['loop','LoopPracticeView()'], ['knight','KnightPracticeView()'], ['relay','RelayPracticeView()'], ['mill','MillPracticeView()']]) {
    assert.ok(hub.includes('case .' + family + ':'));
    assert.ok(hub.includes(view));
  }
  for (const tab of ['Today','Explore','Collection']) {
    assert.match(hub, new RegExp('Label\\s*\\{\\s*Text\\("' + tab + '"\\)\\s*\\}\\s*icon:\\s*\\{\\s*navIcon\\("Nav' + tab + '", selected: tab == \\.' + tab.toLowerCase() + '\\)'));
  }
  assert.match(hub, /NavigationStack/);
  assert.match(hub, /NavigationLink\(value: family\)/);
  assert.match(hub, /Text\("Local practice"\)/);
  assert.match(hub, /ForEach\(matches\)/);
  assert.match(hub, /PracticeFamily\.matching\(query, locale: locale\)/);
  assert.match(hub, /PracticeTrail\.allCases\.filter/);
  assert.match(hub, /ForEach\(trails\)/);
  assert.match(hub, /typeSize.isAccessibilitySize/);
  assert.match(hub, /ViewThatFits\(in: .horizontal\)/);
  assert.match(hub, /BanyanArtwork\(palette: palette\).accessibilityHidden\(true\)/);
  assert.doesNotMatch(hub, /Date\(\)|Timer\.|DailyChallenge|UserDefaults|URLSession|StoreKit|GameKit|0\s*\/\s*5/);
  assert.match(catalog, /static let featured: \[Self\] = \[.magic, .pandiagonal, .loop, .knight, .relay\]/);
  assert.match(root, /onDisappear \{ generation = UUID\(\) \}/);
  assert.doesNotMatch(root, /familySelector|changeFamily/);
});

test('local daily admission uses immutable engine pins and opt-in heavier coverage', () => {
  const daily = read('ios/PanchaTarka/LocalDaily.swift');
  const pinned = daily.match(/static let engineRevision = "([0-9a-f]{40})"/);
  assert.ok(pinned);
  // Saved days carry this admission identity, so a package pin that only adds
  // families must not move it. Changing it needs a daily version migration.
  assert.equal(pinned[1], '66ffb9317d118028d5984c42f2714383a89c3950');
  assert.match(daily, /static let version = 1\b/);
  const coverage = read('Tests/PanchaPlayTests/LocalDailyCoverageTests.swift');
  assert.match(coverage, /environment\["PANCHATARKA_FULL_DAILY_COVERAGE"\] == "1"/);
  const persistence = read('ios/PanchaTarka/LocalDailyPersistence.swift');
  assert.match(persistence, /compareAndSwap/);
  assert.match(persistence, /stored.admission.matches\(prepared.admission\)/);
  assert.doesNotMatch(persistence, /UserDefaults|\.practice\.|URLSession|Date\(\)/);
});

test('daily file backend is isolated and conditional, not a practice store or provider', () => {
  const file = read('ios/PanchaTarka/LocalDailyFileStore.swift');
  assert.match(file, /actor LocalDailyFileStore: LocalDailyAtomicStore/);
  assert.match(file, /PanchaTarkaLocalDaily-v1/);
  assert.match(file, /current\?\.bytes == write\.expected/);
  assert.match(file, /handle.synchronize\(\)/);
  assert.match(file, /rename\(source, destination\)/);
  assert.match(file, /e.key == key/);
  assert.doesNotMatch(file, /UserDefaults|\.practice\.|URLSession|GameKit/);
});

test('local daily coordinator pins, admits, replays and reconciles without practice fallback', () => {
  const file = read('ios/PanchaTarka/LocalDailyCoordinator.swift');
  assert.match(file, /actor LocalDailyCoordinator/);
  assert.match(file, /LocalDailyFileStore\(parentDirectory: parentDirectory\)/);
  assert.match(file, /Task\.detached/);
  assert.match(file, /LocalDailyPersistence\.resolveProfile/);
  assert.match(file, /storage\.compareAndSwap/);
  assert.match(file, /opened\.revision != token\.revision/);
  assert.match(file, /prepared\.admission == token\.admission/);
  assert.match(file, /LocalDailyPersistence\.open/);
  assert.doesNotMatch(file, /UserDefaults|\.practice\.|URLSession|GameKit|Date\(\)/);
});

test('daily typed board adapters are candidates and adopt only authoritative replay', () => {
  const file = read('ios/PanchaTarka/LocalDailyBoardAdapter.swift');
  assert.match(file, /enum LocalDailyMove/);
  assert.match(file, /enum LocalDailyFamilyState/);
  assert.match(file, /func candidate\(_ move: LocalDailyMove\)/);
  assert.match(file, /current\.token\.revision > token\.revision/);
  assert.match(file, /authoritative\.board == candidate\.board/);
  assert.match(file, /receipt\.accepted/);
  assert.doesNotMatch(file, /UserDefaults|\.practice\.|URLSession|GameKit|\.generate\(/);
});

test('native daily activation gates all five typed routes, isolates practice, and commits before rendering', () => {
  const hub = read('ios/PanchaTarka/PracticeHubView.swift');
  const native = read('ios/PanchaTarka/DailyNativeViews.swift');
  const render = read('ios/PanchaTarka/DailyBoardRenderers.swift');
  const gate = read('ios/PanchaTarka/LocalDailyPresentation.swift');
  assert.match(hub, /navigationDestination\(for: LocalDailySlot.self\)/);
  assert.match(hub, /navigationDestination\(for: PracticeFamily.self\)/);
  assert.match(gate, /adapters.count == LocalDailyPlan.puzzleCount/);
  assert.match(gate, /completed.count == session.completedCount/);
  assert.match(native, /DailyPresentation\(ready\)/);
  assert.match(native, /model.record\(candidate\)/);
  assert.match(native, /original.reconcile\(candidate, with: result\)/);
  assert.match(native, /requiresReload/);
  assert.match(native, /accessibilityReduceMotion/);
  assert.match(native, /typeSize.isAccessibilitySize/);
  for (const kind of ['magic','pandiagonal','knight','hunt','loop','relay','mill']) assert.ok(render.includes('case .' + kind));
  assert.doesNotMatch(native+render, /UserDefaults|\.practice\.|\.generate\(|SquarePracticeView\(|HuntPracticeView\(|LoopPracticeView\(|KnightPracticeView\(|RelayPracticeView\(|MillPracticeView\(/);
  assert.doesNotMatch(native+render, /minimumScaleFactor|UIScreen\.main/);
});

test('SwiftUI serif title fonts use supported Font.system design initializer', () => {
  assert.doesNotMatch(read('ios/PanchaTarka/PanchaTarkaApp.swift'), /\.design\(\.serif\)/);
  // Puzzle headings, previously in the app file, now share PanchaUI.swift.
  for (const file of ['PanchaUI.swift','PracticeHubView.swift','DailyNativeViews.swift']) {
    const source = read('ios/PanchaTarka/' + file);
    assert.doesNotMatch(source, /\.design\(\.serif\)/);
    if (file === 'DailyNativeViews.swift') {
      // Today now uses the authored compact wordmark, not a redundant serif heading.
      const today = source.slice(source.indexOf('@MainActor struct DailyTodayView:'), source.indexOf('@MainActor struct DailyBoardScreen:'));
      assert.match(today, /PanchaHubHeader\(landing: true\)/);
      assert.match(read('ios/PanchaTarka/PanchaUI.swift'), /PanchaBrandTitle\(compact: true\)/);
      assert.doesNotMatch(today, /Text\(title\)\.font\(\.system\(\.largeTitle/);
    } else if (file === 'PanchaUI.swift') {
      assert.match(source, /static let headingFont = Font\.system\(\.title2, design: \.serif\)\.weight\(\.semibold\)/);
      assert.match(source, /static let sectionHeadingFont = Font\.system\(\.headline, design: \.serif\)\.weight\(\.semibold\)/);
      assert.match(source, /Text\(title \?\? family\.name\)\s*\.font\(PanchaDesign\.headingFont\)/);
    } else {
      assert.match(source, /Text\(trail\.name\)\s*\.font\(PanchaDesign\.sectionHeadingFont\)/);
    }
  }
});

test('daily board proactively expires on its pinned civil clock and guards candidate and adoption', () => {
  const native = read('ios/PanchaTarka/DailyNativeViews.swift');
  const render = read('ios/PanchaTarka/DailyBoardRenderers.swift');
  assert.match(native, /LocalDailyCalendar\(timeZoneID: slot.day.timeZoneID\)\?\.day\(at: Date\(\)\) == slot.day/);
  assert.match(native, /\.task\(id: slot\)/);
  assert.match(native, /if active == \.active/);
  assert.match(native, /guard !busy, !expireIfNeeded\(\), !requiresReload/);
  assert.match(native, /guard !expireIfNeeded\(\) else \{ await model.refresh\(\); return \}\s*switch adoption/);
  for (const name of ['Select number','Select square','Select tiger','Legal destinations','Select gap','Select pit','Select intersection']) {
    assert.ok(render.includes('Text("' + name + '").frame(minHeight: 44).contentShape(Rectangle())'));
  }
  assert.match(render, /"Capture complete"/);
  assert.match(render, /"Seed target reached"/);
  assert.match(render, /"Mill formed"/);
});

test('cross-owner TestFlight caller forwards only four declared signing values',()=>{
  const source=read('.github/workflows/testflight.yml');
  assert.doesNotMatch(source,/secrets:\s*inherit/);
  const mapping=source.match(/^    secrets:\n((?:      [A-Z_0-9]+: .+\n)+)$/m);
  assert.ok(mapping,'Require explicit secret mapping only at pinned reusable caller');
  const expected=['ASC_KEY_ID','ASC_ISSUER_ID','ASC_KEY_P8','APPLE_TEAM_ID'];
  assert.deepEqual(mapping[1].trimEnd().split('\n').map(line=>line.trim()),expected.map(name=>name+': '+ '$'+'{{ secrets.'+name+' }}'));
  assert.match(source,/uses: mohanpednekar\/\.github\/\.github\/workflows\/ios-testflight\.yml@0f7d6c88359345c650ae740d55b10cb37fcf7911/);
  assert.equal((source.match(/\$\{\{ secrets\./g)||[]).length,4);
});

test('ads are opt-in hint videos only, off in the public build, with demo IDs', () => {
  const spec = read('ios/project.yml');
  const ids = spec.match(/ca-app-pub-\d{16}/g);
  assert.equal(ids.length, 2);
  assert.ok(ids.every(id => id === 'ca-app-pub-3940256099942544'), 'Google demo publisher only');
  const ads = read('ios/PanchaTarka/PanchaAds.swift');
  assert.match(ads, /#if PANCHATARKA_PUBLIC\s+static let enabled = false/);
  assert.match(ads, /publisherPrivacyPersonalizationState = \.disabled/);
  assert.match(ads, /RewardedAd\.load/);
  assert.doesNotMatch(ads, /BannerView|InterstitialAd/);
  const tool = read('ios/PanchaTarka/PanchaHintTool.swift');
  assert.match(tool, /Watch video for \\\(HintBank\.perVideo\) Leaves/);
  assert.match(tool, /wallet\.spend\(\)/);
  for (const name of ['PanchaTarkaApp', 'HuntPracticeView', 'LoopPracticeView', 'KnightPracticeView', 'RelayPracticeView', 'MillPracticeView', 'MeruPracticeView', 'PracticeShell', 'DailyNativeViews']) {
    const view = read('ios/PanchaTarka/' + name + '.swift');
    assert.match(view, /PanchaHintTool\(/, name);
    assert.doesNotMatch(view, /PanchaAds|GoogleMobileAds/, name);
  }
  // These boards get their hint tool from the shared shell.
  for (const name of ['LeapPracticeView', 'TigerTrapPracticeView', 'SeedCapturePracticeView', 'RingMazePracticeView']) {
    const view = read('ios/PanchaTarka/' + name + '.swift');
    assert.match(view, /PracticeShell\(/, name);
    assert.doesNotMatch(view, /PanchaAds|GoogleMobileAds/, name);
  }
  const store = read('ios/PanchaTarka/RemoveAds.swift');
  assert.match(store, /com\.mohanpednekar\.panchatarka\.removeads/);
  assert.match(store, /AppStore\.sync\(\)/);
  const profiles = JSON.parse(read('config/release-profiles.json'));
  assert.equal(profiles.public.advertising, false);
  assert.equal(profiles.public.commerce, false);
  assert.equal(profiles.internalDev.advertising, true);
  assert.equal(profiles.internalDev.commerce, true);
});

test('capture-only pilot pins reviewed shared workflow and exact repository/workflow without expanding authority',()=>{
  const source=read('.github/workflows/testflight.yml');
  assert.match(source,/^permissions:\n  contents: read\n  actions: read\njobs:/m);
  assert.match(source,/uses: mohanpednekar\/\.github\/actions\/mac-admission@9587ffd2899832e44c7748935378b3fcc6372eb5/);
  assert.match(source,/uses: mohanpednekar\/\.github\/\.github\/workflows\/ios-testflight\.yml@0f7d6c88359345c650ae740d55b10cb37fcf7911/);
  assert.match(source,/^      runner: xcode-27\n      min-sdk: '27'$/m);
  assert.doesNotMatch(source,/MAC_RUNNER|xlarge|macos-26/);
  assert.match(source,/^  testflight:\n    needs: \[admission, preflight\]\n    if: needs\.admission\.outputs\.attempt == format\('\{0\}', github\.run_attempt\) && inputs\.internal_only/m);
  assert.match(source,/      final-dev-recheck: true\n      central-queue-id: \$\{\{ inputs\.queue_id \}\}\n      admitted-attempt: \$\{\{ needs\.admission\.outputs\.attempt \}\}\n      internal-only: true/);
  const capture=source.split('      capture-upload-evidence: true\n')[1].split('    # The reusable')[0];
  assert.equal(capture,"      capture-repository: Mohan-Pednekar-Studio/panchatarka\n      capture-repository-id: '1516889559'\n      capture-workflow-id: '473535141'\n");
  assert.deepEqual([...source.matchAll(/^      ([A-Z_0-9]+): \$\{\{ secrets\.([A-Z_0-9]+) \}\}$/gm)].map(m=>[m[1],m[2]]),[['ASC_KEY_ID','ASC_KEY_ID'],['ASC_ISSUER_ID','ASC_ISSUER_ID'],['ASC_KEY_P8','ASC_KEY_P8'],['APPLE_TEAM_ID','APPLE_TEAM_ID']]);
  assert.doesNotMatch(source,/^  (?:push|schedule|pull_request):|leaseReleaseEligible|dev-upload-proof|permissions: write|contents: write|actions: write/m);
});

test('Turagapada board preserves minimum direct targets with compact and scroll fallbacks', () => {
  const metrics = read('ios/PanchaTarka/PracticeGridMetrics.swift');
  const page = read('ios/PanchaTarka/PracticeHubView.swift');
  const view = read('ios/PanchaTarka/KnightPracticeView.swift');
  assert.match(metrics, /static let minimumTouch = 44\.0/);
  assert.match(metrics, /Double\(columns\) \* minimumCell \+ Double\(max\(0, columns - 1\)\) \* spacing \+ 2 \* inset/);
  assert.match(metrics, /minimumCell: max\(minimumTouch, scaledCell\), spacing: 3, inset: 6/);
  assert.match(metrics, /minimumCell: max\(minimumTouch, scaledCell\), spacing: 2, inset: 4/);
  const inset = read('ios/PanchaTarka/PanchaUI.swift').match(/static let pageInset: CGFloat = (\d+)/);
  assert.equal(Number(inset?.[1]), 18);
  assert.match(page, /\.padding\(\.horizontal, PanchaDesign\.pageInset\)/);
  // Deterministic arithmetic of the exact constants above, without claiming
  // actual Swift runtime, ViewThatFits selection or native rendered bounds.
  const offered = 320 - 2 * Number(inset[1]);
  assert.ok(6 * 44 + 5 * 3 + 12 > offered);
  assert.ok(6 * 44 + 5 * 2 + 8 <= offered);
  assert.ok(5 * 44 + 4 * 3 + 12 <= offered);
  assert.ok(6 * 60 + 5 * 2 + 8 > offered);
  assert.match(view, /@ScaledMetric\(relativeTo: \.headline\) private var scaledCell: CGFloat = 44/);
  assert.match(view, /ViewThatFits\(in: \.horizontal\)/);
  assert.match(view, /frame\(minWidth: CGFloat\(regular\.minimumWidth\), idealWidth: CGFloat\(regular\.minimumWidth\)\)/);
  assert.match(view, /frame\(minWidth: CGFloat\(compact\.minimumWidth\), idealWidth: CGFloat\(compact\.minimumWidth\)\)/);
  assert.match(view, /ScrollView\(\.horizontal\)/);
  assert.match(view, /frame\(width: CGFloat\(compact\.minimumWidth\)\)/);
  assert.match(view, /scrollIndicators\(\.visible, axes: \.horizontal\)/);
  assert.match(view, /GridItem\(\.flexible\(minimum: minimum\), spacing: spacing\)/);
  assert.match(view, /frame\(minWidth: minimum, minHeight: minimum\)/);
  assert.match(view, /systemName: "lock.fill"/);
  assert.match(view, /conflict \? ", rule conflict" : ""/);
  assert.doesNotMatch(view, /UIScreen\.main/);
});
