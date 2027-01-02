package com.mohanpednekar.panchatarka;

import android.app.Activity;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.text.Editable;
import android.text.TextWatcher;
import android.widget.EditText;
import android.widget.Button;
import android.widget.GridLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import org.json.JSONArray;
import org.json.JSONObject;
import java.security.SecureRandom;
import java.io.IOException;
import java.util.Arrays;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** First local Android practice slice: Sarvatobhadra, with native neutral rules. */
public final class MainActivity extends Activity {
    // Serialize actual engine and private file access across Activity recreation.
    // A move already in flight can commit before the next Activity restores it.
    private static final ExecutorService ENGINE = Executors.newSingleThreadExecutor();
    private PracticeStore store;
    private PracticeRecord savedRecord;
    private boolean replaceInvalidRecord;
    private final PracticeRecovery recovery = new PracticeRecovery();
    private final SecureRandom random = new SecureRandom();
    private final Button[] cells = new Button[SquarePracticeTransport.CELLS];
    private final Button[] numbers = new Button[SquarePracticeTransport.CELLS];
    private final java.util.ArrayList<Button> extraLevels=new java.util.ArrayList<>();
    private Button beginner, easy, clear, reload;
    private TextView status;
    private int[] givens = new int[16], entries = new int[16];
    private boolean[] conflicts = new boolean[16];
    private String seed, difficulty;
    private boolean busy, ready, solved;
    private int selected = -1;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        ScrollView scroll = new ScrollView(this);
        scroll.setFitsSystemWindows(true);
        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setPadding(dp(16), dp(20), dp(16), dp(20));
        scroll.addView(content);
        setContentView(scroll);

        TextView title = label("PanchaTarka · पंचतर्क", 24);
        content.addView(title);
        TextView squareTitle = label("Sarvatobhadra · सर्वतोभद्र", 20);
        if (android.os.Build.VERSION.SDK_INT >= 28) squareTitle.setAccessibilityHeading(true);
        addCatalogue(content, scroll, squareTitle);
        content.addView(squareTitle);
        content.addView(label("Fill 1–16 once each. Rows, columns and wrapping diagonals must total 34.", 16));

        LinearLayout levels = new LinearLayout(this);
        beginner = button("Beginner", () -> start("beginner"));
        easy = button("Easy", () -> start("easy"));
        levels.addView(beginner, new LinearLayout.LayoutParams(0, -2, 1));
        levels.addView(easy, new LinearLayout.LayoutParams(0, -2, 1));
        content.addView(levels);
        for(String band:ProductPracticeBands.bands("pandiagonal"))if(!"beginner".equals(band)&&!"easy".equals(band)){
            Button level=button(ProductPracticeBands.title(band),()->start(band));
            extraLevels.add(level);content.addView(level);
        }
        status = label("Choose a difficulty to start.", 16);
        status.setAccessibilityLiveRegion(android.view.View.ACCESSIBILITY_LIVE_REGION_POLITE);
        content.addView(status);
        reload = button("Reload saved practice", this::restorePractice);
        content.addView(reload);

        GridLayout board = new GridLayout(this);
        board.setColumnCount(4);
        board.setRowCount(4);
        for (int i = 0; i < cells.length; i++) {
            final int index = i;
            cells[i] = button("·", () -> {
                if (busy || !recovery.canWrite() || !ready || solved || givens[index] != 0) return;
                selected = index;
                render();
            });
            addGridButton(board, cells[i]);
        }
        content.addView(board, new LinearLayout.LayoutParams(-1, -2));

        GridLayout keypad = new GridLayout(this);
        keypad.setColumnCount(4);
        keypad.setRowCount(4);
        for (int i = 0; i < numbers.length; i++) {
            final int value = i + 1;
            numbers[i] = button(Integer.toString(value), () -> edit(value));
            numbers[i].setContentDescription("Enter " + value);
            addGridButton(keypad, numbers[i]);
        }
        content.addView(keypad, new LinearLayout.LayoutParams(-1, -2));
        clear = button("Clear selected cell", () -> edit(0));
        content.addView(clear);
        render();

        store = new PracticeStore(getNoBackupFilesDir());
        restorePractice();
    }

    /** The existing practice remains ready beneath the catalogue. Searching or
     *  opening the list never generates a puzzle or replaces a saved board. */
    private void addCatalogue(LinearLayout page, ScrollView scroll, TextView squareTitle) {
        EditText search = new EditText(this);
        search.setHint("Search puzzles");
        search.setSingleLine(true);
        search.setMinHeight(dp(48));
        search.setSelectAllOnFocus(false);
        page.addView(search);
        TextView count = label("", 14);
        count.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        LinearLayout results = new LinearLayout(this);
        results.setOrientation(LinearLayout.VERTICAL);
        boolean[] showAll = {false};
        Button browse = button("Browse all puzzles", () -> {});
        Button clearSearch = button("Clear search", () -> {});
        LinearLayout tools = new LinearLayout(this);
        tools.setOrientation(LinearLayout.HORIZONTAL);
        tools.addView(browse, new LinearLayout.LayoutParams(0, -2, 1));
        tools.addView(clearSearch, new LinearLayout.LayoutParams(0, -2, 1));
        page.addView(tools);
        page.addView(count);
        page.addView(results);
        Runnable update = () -> {
            String query = search.getText().toString();
            boolean filtering = !CatalogueSearch.matches("", query);
            boolean expanded = showAll[0] || filtering;
            int matches = 0;
            for (int i = 0; i < results.getChildCount(); i++) {
                Button row = (Button) results.getChildAt(i);
                boolean match = CatalogueSearch.matches(row.getText().toString(), query);
                row.setVisibility(match ? View.VISIBLE : View.GONE);
                if (match) matches++;
            }
            results.setVisibility(expanded ? View.VISIBLE : View.GONE);
            count.setVisibility(expanded ? View.VISIBLE : View.GONE);
            count.setText(matches == 0 ? "No matching puzzles" :
                matches + (matches == 1 ? " puzzle found" : " puzzles found"));
            browse.setText(showAll[0] && !filtering ? "Hide puzzle list" : "Browse all puzzles");
            clearSearch.setVisibility(query.isEmpty() ? View.GONE : View.VISIBLE);
        };
        populateCatalogue(results, () -> {
            showAll[0] = false;
            search.setText("");
            search.clearFocus();
            InputMethodManager keyboard = getSystemService(InputMethodManager.class);
            if (keyboard != null) keyboard.hideSoftInputFromWindow(search.getWindowToken(), 0);
            // Move only the viewport; the existing square state is untouched.
            scroll.post(() -> scroll.smoothScrollTo(0, squareTitle.getTop()));
            update.run();
        });

        browse.setOnClickListener(v -> {
            boolean hiding = showAll[0] && CatalogueSearch.matches("", search.getText().toString());
            showAll[0] = !hiding;
            // A browse action shows the complete catalogue, never a stale filter.
            search.setText("");
            update.run();
        });
        clearSearch.setOnClickListener(v -> {
            showAll[0] = false;
            search.setText("");
            update.run();
        });
        search.addTextChangedListener(new TextWatcher() {
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            public void onTextChanged(CharSequence s, int start, int before, int count) { update.run(); }
            public void afterTextChanged(Editable s) {}
        });
        update.run();
        // Do not launch the keyboard over the board on app startup.
        page.setFocusableInTouchMode(true);
        page.requestFocus();
    }

    private void populateCatalogue(LinearLayout content, Runnable currentPuzzle) {
        // Keep the original square route, controller and durable record.
        // Graph practice has its own non-exported Activity and files.
        Button current = button("Sarvatobhadra · सर्वतोभद्र · Pandiagonal Magic Square", currentPuzzle);
        content.addView(current);
        Button magic = button("Bhadra Ganita · भद्रगणित · Magic Square", this::openMagic);
        magic.setAllCaps(false);
        content.addView(magic);
        Button knight = button("Turagapada · तुरगपद · Knight’s Tour", this::openKnight);
        knight.setAllCaps(false);
        content.addView(knight);
        Button relay = button("Pallanguzhi · பல்லாங்குழி · Seed-sowing tactics", this::openRelay);
        relay.setAllCaps(false);
        content.addView(relay);
        Button mill = button("Navakankari · ಸಾಲು ಮನೆ ಆಟ · Nine Men’s Morris placement tactics", this::openMill);
        mill.setAllCaps(false);
        content.addView(mill);
        Button meru=button("Meru Prastara · मेरु प्रस्तार · Number Pyramid",this::openPyramid);
        meru.setAllCaps(false);content.addView(meru);
        for(String[] route:new String[][]{{"pretwa","Pretwa · बिहार · Bihar · Circle-board capture tactics"},{"dashGuti","Dash Guti · वाराणसी · Varanasi · Two-triangle capture tactics"},{"terhuchu","Terhüchü · Nagaland · Angami Naga capture tactics"},{"tigerTrap","Bagh Bandi · বাঘ বন্দি · Trap the tigers"}}){
            Button capture=button(route[1],()->openLeap(route[0]));capture.setAllCaps(false);content.addView(capture);
        }
        for(String[] route:new String[][]{{"seedCapture","Vai Lung Thlan · Mizoram · Mizo seed capture"},{"ringMaze","Chakravyuha · चक्रव्यूह · Ring maze"}}){
            Button regional=button(route[1],()->openRegional(route[0]));regional.setAllCaps(false);content.addView(regional);
        }
        content.addView(button("Pulli Kolam · புள்ளிக் கோலம் · Single-loop practice", () -> openGraph("loop")));
        content.addView(button("Aadu Puli Attam · ஆடு புலி ஆட்டம் · Goat & Tiger", () -> openGraph("hunt")));
    }

    private void openMagic() {
        // Normal player-visible local route; no intent extras or provider state.
        startActivity(new android.content.Intent(this, MagicPracticeActivity.class));
    }

    private void openKnight() {
        startActivity(new android.content.Intent(this, KnightPracticeActivity.class));
    }

    private void openRelay() {
        startActivity(new android.content.Intent(this, RelayPracticeActivity.class));
    }

    private void openMill() {
        startActivity(new android.content.Intent(this, MillPracticeActivity.class));
    }

    private void openPyramid() {
        startActivity(new android.content.Intent(this, PyramidPracticeActivity.class));
    }

    private void openRegional(String family){
        android.content.Intent intent=new android.content.Intent(this,RegionalPracticeActivity.class);
        intent.putExtra(RegionalPracticeActivity.ROUTE,family);startActivity(intent);
    }
    private void openLeap(String family) {
        android.content.Intent intent=new android.content.Intent(this,LeapPracticeActivity.class);
        intent.putExtra(LeapPracticeActivity.ROUTE,family);startActivity(intent);
    }

    private void openGraph(String family) {
        android.content.Intent intent = new android.content.Intent(this, GraphPracticeActivity.class);
        intent.putExtra(GraphPracticeActivity.ROUTE, family);
        startActivity(intent);
    }

    private int dp(int n) { return Math.round(n * getResources().getDisplayMetrics().density); }
    private TextView label(String text, int size) {
        TextView v = new TextView(this);
        v.setText(text);
        v.setTextSize(size);
        v.setPadding(0, dp(5), 0, dp(5));
        return v;
    }
    private Button button(String text, Runnable action) {
        Button b = new Button(this);
        b.setText(text);
        b.setAllCaps(false);
        b.setGravity(Gravity.CENTER);
        b.setMinHeight(dp(48));
        b.setMinWidth(0);
        b.setMinimumWidth(0);
        b.setOnClickListener(v -> action.run());
        return b;
    }
    private void addGridButton(GridLayout grid, Button button) {
        GridLayout.LayoutParams params = new GridLayout.LayoutParams();
        params.width = 0;
        params.height = GridLayout.LayoutParams.WRAP_CONTENT;
        params.rowSpec = GridLayout.spec(GridLayout.UNDEFINED, 1, GridLayout.FILL);
        params.columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1, 1f);
        params.setMargins(dp(2), dp(2), dp(2), dp(2));
        button.setMinHeight(dp(52));
        button.setPadding(dp(2), dp(4), dp(2), dp(4));
        grid.addView(button, params);
    }

    private void restorePractice() {
        if (busy) return;
        recovery.requireReload();
        setBusy(true, "Restoring saved practice…");
        ENGINE.execute(() -> {
            final PracticeRecord record;
            try {
                record = store.read();
            } catch (PracticeStore.InvalidRecord corrupt) {
                showEmptyPractice(null, true, true, "Saved practice is unreadable. Choose a difficulty to start again.");
                return;
            } catch (IOException | RuntimeException | LinkageError unavailable) {
                showEmptyPractice(null, false, false, "Saved practice could not be read. Reload saved practice to reconcile.");
                return;
            }
            if (record == null) {
                showEmptyPractice(null, false, true, "Choose a difficulty to start.");
                return;
            }
            try {
                // Recreate the actual board from its exact accepted seed,
                // then ask the same real engine to evaluate the saved entries.
                Square generated = Square.parse(SquarePracticeTransport.generate(record.difficulty, record.seed),
                        record.difficulty, record.seed);
                int[] restored = record.entries();
                if (!matchesLockedClues(generated.givens, restored)) {
                    // A real generated clue contradicts the stored entry, so
                    // this record is genuinely incompatible. Only an explicit
                    // new choice may replace it using its exact expected record.
                    showEmptyPractice(record, false, true, "Saved practice is incompatible. Choose a difficulty to start again.");
                    return;
                }
                Square evaluated = Square.parse(SquarePracticeTransport.evaluate(record.difficulty, record.seed, restored),
                        record.difficulty, record.seed);
                requireMatchingGivens(generated.givens, evaluated, restored);
                publish(evaluated, record, true);
            } catch (Exception | LinkageError unavailable) {
                // Engine failure is not proof of corrupt saved progress. Keep
                // all writes fenced until a real restore succeeds.
                showEmptyPractice(record, false, false, "Saved practice could not be restored. Reload saved practice to reconcile.");
            }
        });
    }

    private void showEmptyPractice(PracticeRecord expected, boolean replaceInvalid, boolean writable, String message) {
        runOnUiThread(() -> {
            if (isDestroyed()) return;
            savedRecord = expected;
            replaceInvalidRecord = replaceInvalid;
            ready = false;
            selected = -1;
            solved = false;
            // This may be an explicit reload from an uncertain commit. Never
            // leave the previous unverified board visible as current practice.
            givens = new int[16];
            entries = new int[16];
            conflicts = new boolean[16];
            difficulty = null;
            seed = null;
            if (writable) recovery.reconciled(); else recovery.requireReload();
            setBusy(false, message);
        });
    }

    private void start(String level) {
        if (busy || !recovery.canWrite()) return;
        final String nextSeed = Long.toUnsignedString(random.nextLong());
        final PracticeRecord expected = savedRecord;
        final boolean replaceInvalid = replaceInvalidRecord;
        setBusy(true, "Preparing a puzzle…");
        ENGINE.execute(() -> {
            try {
                Square result = Square.parse(SquarePracticeTransport.generate(level, nextSeed), level, nextSeed);
                PracticeRecord next = new PracticeRecord(level, nextSeed, result.givens);
                // Generation itself is a successful real-engine operation, with
                // its actual locked clues and initial blanks as the first record.
                if (commitAccepted(expected, next, replaceInvalid)) publish(result, next, true);
            } catch (Exception | LinkageError unavailable) {
                reportFailure("Puzzle unavailable. Try another difficulty.");
            }
        });
    }

    private void edit(int value) {
        if (busy || !recovery.canWrite() || !ready || solved || selected < 0 || givens[selected] != 0) return;
        final int[] candidate = entries.clone();
        candidate[selected] = value;
        final String level = difficulty, currentSeed = seed;
        final int[] expectedGivens = givens.clone();
        final PracticeRecord expected = savedRecord;
        setBusy(true, "Checking…");
        ENGINE.execute(() -> {
            try {
                if (expected == null) throw new IllegalStateException("No accepted practice");
                Square result = Square.parse(SquarePracticeTransport.evaluate(level, currentSeed, candidate), level, currentSeed);
                requireMatchingGivens(expectedGivens, result, candidate);
                PracticeRecord next = new PracticeRecord(level, currentSeed, candidate);
                if (commitAccepted(expected, next, false)) publish(result, next, false);
            } catch (Exception | LinkageError unavailable) {
                reportFailure("Could not check this move. Try again.");
            }
        });
    }

    private boolean commitAccepted(PracticeRecord expected, PracticeRecord next, boolean replaceInvalid) {
        try {
            store.commit(expected, next, replaceInvalid);
            return true;
        } catch (IOException | RuntimeException | LinkageError uncertain) {
            // CAS conflict or post-finish readback can mean disk is newer than
            // the displayed snapshot. Never retry a write from stale memory.
            runOnUiThread(() -> {
                if (isDestroyed()) return;
                recovery.requireReload();
                selected = -1;
                setBusy(false, "Saved progress is uncertain. Reload saved practice before editing or starting again.");
            });
            return false;
        }
    }

    private static boolean matchesLockedClues(int[] givens, int[] candidate) {
        for (int i = 0; i < givens.length; i++) {
            if (givens[i] != 0 && givens[i] != candidate[i]) return false;
        }
        return true;
    }

    private static void requireMatchingGivens(int[] expected, Square response, int[] candidate) {
        if (!Arrays.equals(expected, response.givens)) throw new IllegalStateException("Puzzle clues changed");
        if (!matchesLockedClues(expected, candidate)) throw new IllegalStateException("Locked clue changed");
    }

    private void reportFailure(String message) {
        runOnUiThread(() -> {
            if (!isDestroyed()) setBusy(false, message);
        });
    }

    private void publish(Square value, PracticeRecord record, boolean clearSelection) {
        runOnUiThread(() -> {
            if (isDestroyed()) return;
            // Restore was engine-validated from a committed record; new or edited
            // accepted state reaches here only after a verified atomic commit.
            savedRecord = record;
            replaceInvalidRecord = false;
            difficulty = record.difficulty;
            seed = record.seed;
            givens = value.givens.clone();
            entries = record.entries();
            conflicts = value.conflicts.clone();
            solved = value.solved;
            ready = true;
            recovery.reconciled();
            if (clearSelection) selected = -1;
            setBusy(false, solved ? "Solved!" : "Target: 34 · Tap a blank cell, then a number.");
        });
    }

    private void setBusy(boolean value, String message) {
        busy = value;
        status.setText(message);
        render();
    }
    private void render() {
        boolean writable = !busy && recovery.canWrite();
        beginner.setEnabled(writable);
        easy.setEnabled(writable);
        for(Button level:extraLevels)level.setEnabled(writable);
        reload.setVisibility(recovery.canWrite() ? android.view.View.GONE : android.view.View.VISIBLE);
        reload.setEnabled(!busy && !recovery.canWrite());
        for (int i = 0; i < cells.length; i++) {
            boolean given = givens[i] != 0, chosen = selected == i;
            String number = entries[i] == 0 ? "·" : Integer.toString(entries[i]);
            cells[i].setText((chosen ? "[" + number + "]" : number) + (conflicts[i] ? " !" : "") + (given ? "\nClue" : ""));
            cells[i].setEnabled(writable && ready && !solved && !given);
            cells[i].setSelected(chosen);
            cells[i].setTextColor(conflicts[i] ? 0xffb00020 : 0xff202020);
            cells[i].setContentDescription("Row " + (i/4+1) + ", column " + (i%4+1) +
                    ", " + (entries[i] == 0 ? "blank" : number) + (given ? ", given" : "") +
                    (conflicts[i] ? ", conflict" : "") + (chosen ? ", selected" : ""));
        }
        for (Button n : numbers) n.setEnabled(writable && ready && !solved && selected >= 0);
        clear.setEnabled(writable && ready && !solved && selected >= 0);
    }

    // No Bundle progress or Activity-bound executor: the next Activity
    // restores the durable accepted record on the shared serial worker.
    private static final class Square {
        final int[] givens;
        final boolean[] conflicts;
        final boolean solved;

        private Square(int[] givens, boolean[] conflicts, boolean solved) {
            this.givens = givens;
            this.conflicts = conflicts;
            this.solved = solved;
        }

        static Square parse(String json, String difficulty, String seed) throws Exception {
            JSONObject response = new JSONObject(json);
            if (response.has("error") && !response.isNull("error")) throw new IllegalStateException("Practice rejected");
            if (response.getInt("schemaVersion") != SquarePracticeTransport.schema(difficulty) || response.getInt("recipeVersion") != 1 ||
                    !response.getString("family").equals("pandiagonal") ||
                    !response.getString("difficulty").equals(difficulty) ||
                    !response.getString("seed").equals(seed)) throw new IllegalStateException("Wrong practice identity");
            JSONObject square = response.getJSONObject("square");
            if (square.getInt("size") != 4 || square.getInt("target") != 34) throw new IllegalStateException("Wrong practice grid");
            JSONArray data = square.getJSONArray("givens");
            if (data.length() != 16) throw new IllegalStateException("Wrong given count");
            int[] givens = new int[16];
            for (int i = 0; i < givens.length; i++) {
                if (!data.isNull(i)) {
                    givens[i] = data.getInt(i);
                    if (givens[i] < 1 || givens[i] > 16) throw new IllegalStateException("Invalid given");
                }
            }
            boolean[] conflicts = new boolean[16];
            JSONArray bad = square.getJSONArray("conflicts");
            for (int i = 0; i < bad.length(); i++) {
                int index = bad.getInt(i);
                if (index < 0 || index >= 16) throw new IllegalStateException("Invalid conflict");
                conflicts[index] = true;
            }
            return new Square(givens, conflicts, square.getBoolean("solved"));
        }
    }
}
