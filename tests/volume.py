"""Exercise the packaged journal engine in Chromium. Serve ios/Web at localhost:4971."""
from pathlib import Path
import os
import shutil
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH") or shutil.which("chromium"))
 p=b.new_page()
 source=Path("ios/Web/bundle.js").read_text().replace("  function id2() {","""
  window.volumeTest=async n=>{
    const book=Ry2(false);
    const first=un3(book,'Pengeluaran',1000);
    book.events=Array.from({length:n},()=>({...first,id:$t5()}));
    const start=performance.now();
    const valid=Mi3(book);
    const total=Ly2(valid).total;
    const validated=performance.now();
    const matches=Bn3(valid).filter(e=>matchEntry("Rp1.000",e,()=>"",()=>""));
    const searched=performance.now();
    if(matches.length!==n)throw Error("Search");
    const data=await z33(valid);
    const archived=performance.now();
    const restored=await w32(data);
    const read=performance.now();
    if(total!==-1000*n || restored.events.length!==n || Ly2(restored).total!==total)throw Error("Totals");
    if(W43(100,79).threshold!=='normal'||W43(100,80).threshold!=='warning'||W43(100,100).threshold!=='reached')throw Error("Budget");
    let rejected=false;
    try{await w32(data.replace("1000","9999"))}catch{rejected=true}
    if(!rejected)throw Error("Corrupt archive");
    return {n,bytes:new Blob([data]).size,balance:total,
      validateBalanceMs:Math.round(validated-start),searchMs:Math.round(searched-validated),
      archiveMs:Math.round(archived-searched),restoreMs:Math.round(read-archived)};
  };
  function id2() {""")
 p.route("**/bundle.js",lambda route:route.fulfill(body=source,content_type="text/javascript"))
 p.goto(os.getenv("SAKOO_TEST_URL","http://localhost:4971"))
 for count in (10000,50000):print(p.evaluate("n=>volumeTest(n)",count))
