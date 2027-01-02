import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

const read = path => readFileSync(new URL('../'+path,import.meta.url),'utf8');
const colors = path => [...read(path).matchAll(/:root\{([^}]+)\}/g)].map(([,tokens]) =>
    Object.fromEntries([...tokens.matchAll(/--(\w+):#([0-9a-f]{6})/gi)].map(([,name,hex])=>[name,hex])));
const luminance = hex=>[0,2,4].map(i=>parseInt(hex.slice(i,i+2),16)/255)
    .map(v=>v<=0.04045?v/12.92:((v+0.055)/1.055)**2.4)
    .reduce((sum,v,i)=>sum+v*[0.2126,0.7152,0.0722][i],0);
const contrast = (a,b)=>(Math.max(luminance(a),luminance(b))+.05)/(Math.min(luminance(a),luminance(b))+.05);

test('game text and player marker use consistent heritage color with readable contrast in both modes',()=>{
    const game=colors('web/style.css'), landing=colors('web/landing.css');
    assert.equal(game.length,2);
    assert.equal(landing.length,2);
    const css=read('web/style.css');
    assert.match(css,/#status\{[^}]*color:var\(--gold\)/);
    assert.match(css,/\.selected\{outline:3px solid var\(--gold\);background:var\(--selected\)\}/);
    assert.match(css,/\.point\.player\{background:var\(--gold\);color:var\(--paper\)\}/);
    for(let i=0;i<2;i++){
        const g=game[i];
        assert.equal(g.gold,landing[i].gold);
        for(const [fg,bg] of [['gold','paper'],['gold','card'],['paper','gold'],['ink','paper'],['ink','card'],['ink','selected'],['paper','ink']])
            assert.ok(contrast(g[fg],g[bg])>=4.5,modeName(i)+' '+fg+' on '+bg);
        assert.ok(contrast(g.gold,g.selected)>=3,modeName(i)+' selected outline');
    }
});
function modeName(index){return index===0?'light':'dark'}
