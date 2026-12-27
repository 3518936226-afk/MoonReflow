// This is the public JS host. Only the generated bridge knows the ABI.
import * as engine from '../_build/js/release/build/bridge/bridge.js';

const MAX = 2147483647;
function integer(n, name, low=0, high=MAX) {
  if (!Number.isSafeInteger(n) || n<low || n>high) {
    throw new RangeError(name+' must be an integer in ['+low+', '+high+']');
  }
  return n;
}
function bool(b, name) {
  if (typeof b!=='boolean') throw new TypeError(name+' must be a boolean');
  return b;
}
function text(s) {
  if (typeof s!=='string' || (String.prototype.isWellFormed ? !s.isWellFormed() : /[\uD800-\uDFFF]/u.test(s))) {
    throw new TypeError('Expected complete Unicode scalars. Use push(Uint8Array) for byte streams.');
  }
  return s;
}
const extent=(n,key)=>integer(n,key,1,1048576);
const tab=n=>integer(n,'tabStop',1,256);
const style=n=>integer(n,'style',-2147483648);
const parsed=JSON.parse;
const optional=n=>n<0?null:integer(n,'physical row',0,Number.MAX_SAFE_INTEGER);

export class StreamError extends Error {
  constructor({error,offset,need}) {
    super('MoonReflow '+error+' at byte '+offset+(need?' (missing '+need+')':''));
    this.name='StreamError';
    this.code=error;
    this.offset=offset;
    this.need=need;
  }
}
function checked(result) {
  if(result!=='null') throw new StreamError(parsed(result));
}

export function wrap(value,{width=80,tabStop=8,ambiguousWide=false}={}) {
  return parsed(engine.wrap(text(value),extent(width,'width'),tab(tabStop),bool(ambiguousWide,'ambiguousWide')));
}
export function columns(value,ambiguousWide=false) {
  return engine.columns(text(value),bool(ambiguousWide,'ambiguousWide'));
}
export function boundaries(value) {
  return parsed(engine.segments(text(value)));
}

// A patch assumes delivery in order from one reader. Reset after a dropped
// update. Both arguments are borrowed. The returned array is new.
export function applyPatch(previous,{shift,length,updates}) {
  const rows=Array.from({length:integer(length,'length',0,1048576)},(_,i)=>previous[i+shift]);
  for(const [y,row] of updates) rows[integer(y,'row',0,length-1)]=row;
  if(rows.includes(undefined)) throw new Error('Missing screen data. Reset the reader.');
  return rows;
}

export function palette(id) {
  return parsed(engine.palette(style(id)));
}
export function styleId(fg=-1,bold=false) {
  return engine.styleId(integer(fg,'fg',-1,255),bool(bold,'bold'));
}

export class Transcript {
  #v;
  #d;
  #ansi;
  #max;
  constructor({width=80,height=24,keepLines=MAX,cacheLines=512,tabStop=8,
               ambiguousWide=false,maxLineUnits=MAX-1,ansi=false}={}) {
    this.#ansi=bool(ansi,'ansi');
    this.#d=ansi?engine.ansiReader():engine.decoder();
    this.#v=engine.create(extent(width,'width'),extent(height,'height'),
      integer(keepLines,'keepLines',1),integer(cacheLines,'cacheLines',1,65536),
      tab(tabStop),bool(ambiguousWide,'ambiguousWide'));
    this.#max=integer(maxLineUnits,'maxLineUnits',0,MAX-1);
  }
  get bytePosition() {
    return integer(this.#ansi?engine.ansiPosition(this.#d):engine.position(this.#d),'bytePosition',0,Number.MAX_SAFE_INTEGER);
  }
  push(bytes) {
    if (!(bytes instanceof Uint8Array)) throw new TypeError('Expected Uint8Array');
    if(!Number.isSafeInteger(this.bytePosition+bytes.length))throw new RangeError('Byte offset overflow');
    checked((this.#ansi?engine.ansiIngest:engine.ingest)(this.#d,this.#v,bytes,this.#max));
  }
  finish() {
    checked(this.#ansi?engine.ansiFinish(this.#d,this.#v,this.#max):engine.finish(this.#d));
  }
  append(value,id) {
    if(this.#ansi) {
      if(id!==undefined) throw new TypeError('Explicit styles require plain input mode');
      checked(engine.ansiAppend(this.#d,this.#v,text(value),this.#max));
    } else {
      this.finish();
      if(!engine.appendStyled(this.#v,text(value),style(id===undefined?0:id),this.#max)) throw new RangeError('Source limit exceeded');
    }
  }
  resize(width,height) { engine.resize(this.#v,extent(width,'width'),extent(height,'height')); }
  frame() { return parsed(engine.frame(this.#v)); }
  styledFrame() { return parsed(engine.styledFrame(this.#v)); }
  #reader(screen,update,{allowShift=true}={}) {
    bool(allowShift,'allowShift');
    let handle=screen();
    return Object.freeze({
      read:()=>parsed(update(handle,this.#v,allowShift)),
      reset:()=>{handle=screen()}
    });
  }
  reader(options) { return this.#reader(engine.screen,engine.update,options); }
  styledReader(options) { return this.#reader(engine.styledScreen,engine.styledUpdate,options); }
  source(line) { return parsed(engine.source(this.#v,integer(line,'line'))); }
  selectedText(a,b) {
    return parsed(engine.selectedText(this.#v,integer(a.line,'line'),integer(a.offset,'offset'),
      integer(b.line,'line'),integer(b.offset,'offset')));
  }
  find(needle,{line,offset=0,maxLines=MAX}={}) {
    return parsed(engine.find(this.#v,text(needle),line===undefined?-1:integer(line,'line'),
      integer(offset,'offset'),integer(maxLines,'maxLines')));
  }
  pin(line,offset=0,at=0) {
    return engine.pin(this.#v,integer(line,'line'),integer(offset,'offset'),integer(at,'at'));
  }
  hit(row,column) {
    return parsed(engine.hit(this.#v,integer(row,'row'),integer(column,'column')));
  }
  locate(line,offset) {
    return parsed(engine.locate(this.#v,integer(line,'line'),integer(offset,'offset')));
  }
  follow() { engine.follow(this.#v); }
  scroll(delta) { engine.scroll(this.#v,integer(delta,'delta',-2147483648)); }
  restyle(line,start,end,id) {
    return engine.restyle(this.#v,integer(line,'line'),integer(start,'start'),integer(end,'end'),style(id));
  }
  edit(line,start,end,insert,id=0) {
    checked(this.#ansi?engine.ansiCheck(this.#d):engine.finish(this.#d));
    style(id);
    integer(start,'start');integer(end,'end');text(insert);
    integer(line,'line');
    if(end<start) return false;
    // The core checks the range. Only a growing edit needs the host's stricter cap.
    const growth=insert.length-(end-start);
    if(growth>0 && engine.sourceLength(this.#v,line)+growth>this.#max) return false;
    return engine.editStyled(this.#v,line,start,end,insert,id);
  }
  measure(budget=256) { return engine.measure(this.#v,integer(budget,'budget')); }
  measureSlice(budget=65536) { return engine.measureSlice(this.#v,integer(budget,'budget')); }
  get measuredLines() { return engine.measuredLines(this.#v); }
  get totalRows() { return optional(engine.totalRows(this.#v)); }
  rank(line,offset=0) {
    return optional(engine.rank(this.#v,integer(line,'line'),integer(offset,'offset')));
  }
  seek(position) { return engine.seek(this.#v,integer(position,'position',0,Number.MAX_SAFE_INTEGER)); }
}
