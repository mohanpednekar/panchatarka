import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, mkdtempSync, rmSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root=fileURLToPath(new URL('../',import.meta.url));
const src='android/app/src/main/java/com/mohanpednekar/panchatarka/';
const main=readFileSync(join(root,src,'MainActivity.java'),'utf8');
const search=main.slice(main.indexOf('private void addCatalogue('),main.indexOf('private void populateCatalogue('));
const routes=main.slice(main.indexOf('private void populateCatalogue('),main.indexOf('private void openMagic()'));

test('catalogue controls precede existing board, expand/filter only the same actual visible routes',()=>{
    assert.ok(main.indexOf('addCatalogue(content, scroll, squareTitle)')<main.indexOf('GridLayout board = new GridLayout(this)'));
    for(const title of ['Search puzzles','Browse all puzzles','Clear search','Hide puzzle list','No matching puzzles'])assert.ok(search.includes('"'+title+'"'));
    assert.match(search,/search\.setHint\("Search puzzles"\)/);
    assert.doesNotMatch(search,/search\.setContentDescription/);
    assert.match(search,/search\.setMinHeight\(dp\(48\)\)/);
    assert.match(search,/populateCatalogue\(results,/);
    assert.match(search,/search\.addTextChangedListener/);
    assert.match(search,/row\.setVisibility\(match \? View\.VISIBLE : View\.GONE\)/);
    assert.match(search,/results\.setVisibility\(expanded \? View\.VISIBLE : View\.GONE\)/);
    assert.match(search,/boolean\[\] showAll = \{false\}/);
    assert.match(search,/count\.setAccessibilityLiveRegion\(View\.ACCESSIBILITY_LIVE_REGION_POLITE\)/);
    assert.match(search,/scroll\.post\(\(\) -> scroll\.smoothScrollTo\(0, squareTitle\.getTop\(\)\)\)/);
    assert.doesNotMatch(search,/restorePractice\(|start\(|edit\(|store\.|save\(|seed\s*=|difficulty\s*=/);
    for(const name of ['Sarvatobhadra','Bhadra Ganita','Turagapada','Pallanguzhi','Navakankari','Meru Prastara','Pretwa','Dash Guti','Terhüchü','Bagh Bandi','Vai Lung Thlan','Chakravyuha','Pulli Kolam','Aadu Puli Attam'])assert.ok(routes.includes(name),name);
    assert.match(routes,/button\("Sarvatobhadra[^"]+", currentPuzzle\)/);
    assert.match(routes,/openGraph\("loop"\)/);
    assert.match(routes,/openGraph\("hunt"\)/);
});

test('real Java search helper handles script, accents, punctuation and non-matches',()=>{
    const out=mkdtempSync(join(tmpdir(),'pancha-catalogue-search-'));
    try {
        execFileSync('java',['-m','jdk.compiler/com.sun.tools.javac.Main','-d',out,join(root,src,'CatalogueSearch.java'),join(root,'android/tools/CatalogueSearchSmoke.java')],{stdio:'pipe'});
        const result=execFileSync('java',['-cp',out,'com.mohanpednekar.panchatarka.CatalogueSearchSmoke'],{encoding:'utf8'});
        assert.match(result,/12 assertions passed/);
    } finally {rmSync(out,{recursive:true,force:true})}
});
