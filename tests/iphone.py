"""Serve ios/Web at localhost:4971. This exercises the WK message contract with a synthetic key."""
import sys
import subprocess
import os
import shutil
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH") or shutil.which("chromium"))
 p=b.new_page(viewport=dict(width=375,height=812),has_touch=True,is_mobile=True)
 p.set_default_timeout(6500)
 errors=[]
 p.on("pageerror",lambda e:errors.append(str(e)))
 p.add_init_script("""
 window.calls=[]; window.exportsSent=[];
 window.webkit={messageHandlers:{sakoo:{postMessage:async o=>{
   calls.push(o.action==='tab'?o.tab:o.action)
   if(o.action==='share') exportsSent.push([o.name,o.data.length])
   if(o.action==='read') return sessionStorage.cancel?'':btoa('X'.repeat(32))
   return true
 }}}}
 document.addEventListener('DOMContentLoaded',()=>{
  document.documentElement.style.setProperty('--window-top','50px')
  document.documentElement.style.setProperty('--window-bottom','34px')
 })
 """)
 # Only cloud.js differs in Web since Build 12. Keep the origin and IndexedDB.
 upgrade = "--upgrade" in sys.argv
 if upgrade:
  old=subprocess.check_output(["git","show","62524d9:ios/Web/cloud.js"])
  p.route("**/cloud.js",lambda route:route.fulfill(body=old,content_type="text/javascript"))
 p.goto(os.getenv("SAKOO_TEST_URL","http://localhost:4971/index.html"))
 def click(t):p.get_by_role('button',name=t,exact=True).last.tap()
 def go(i):
  p.evaluate('i=>window.sakTab(i)',i)
  p.wait_for_function('i=>location.hash==="#"+i',arg=i)
  p.wait_for_timeout(125)
  assert p.evaluate('document.documentElement.scrollWidth<=innerWidth'),i
 def done():p.locator('.appManage,.appGate').wait_for(state='detached')
 def submit(*values):
  d=p.locator('.appManage:visible,.appGate:visible')
  for i,v in enumerate(values):d.locator('input').nth(i).fill(v)
  d.locator('.primary').tap()
 p.locator('.walkFrame').wait_for()
 if "--matrix" in sys.argv:
  click('Coba jurnal contoh')
  click('Lewati tur')
  for w,h,t,bottom in [(375,667,20,0),(375,812,50,34),(390,844,47,34),(393,852,59,34),(402,874,62,34),(414,896,48,34),(430,932,59,34),(440,956,62,34)]:
   p.set_viewport_size(dict(width=w,height=h))
   p.evaluate("([t,b])=>{const s=document.documentElement.style;s.setProperty('--window-top',t+'px');s.setProperty('--window-bottom',b+'px')}",[t,bottom])
   for theme in ['light','dark']:
    p.emulate_media(color_scheme=theme)
    for i in [0,1,*range(3,19)]:
     p.evaluate('i=>{location.hash=String(i);scrollTo(0,0)}',i)
     p.wait_for_timeout(125)
     bad=p.evaluate("""()=>[...document.querySelectorAll('main button,main select,main h1,main input')].filter(e=>{const r=e.getBoundingClientRect();return r.width>0&&(r.left<-.5||r.right>innerWidth+.5||e.scrollWidth>e.clientWidth+2)}).map(e=>[e.tagName,e.className,e.innerText.slice(0,22),e.scrollWidth-e.clientWidth])""")
     assert not bad,(w,h,theme,i,bad)
     assert p.evaluate("document.documentElement.scrollWidth<=innerWidth && !!document.querySelector('main h1')"),(w,theme,i)
   print('done',w,h,flush=True)
  assert not errors,errors
  sys.exit(0)
 for width,height in [(320,568),(375,812)]:
  p.set_viewport_size(dict(width=width,height=height))
  p.wait_for_function("""()=>{
   const ring=document.querySelector('.walkFrame'), target=document.querySelector('.tryDemo')
   const a=ring.getBoundingClientRect(), b=target.getBoundingClientRect()
   return ['left','top','width','height'].every(k=>Math.abs(a[k]-b[k])<1)
    && getComputedStyle(target).borderRadius===getComputedStyle(ring).borderRadius
    && b.bottom<innerHeight-34 && document.querySelector('.walkCard').getBoundingClientRect().bottom < b.top
  }""")
 click('Coba jurnal contoh')
 for name in ['Riwayat','Rencana','Tabungan','Ringkasan','Catat']:
  target=p.locator('[aria-describedby=walkText]')
  p.wait_for_function("""name=>{
    const t=document.querySelector('[aria-describedby=walkText]')
    return t && (t.dataset.walk || t.ariaLabel)===name && t.offsetWidth>0
  }""",arg=name)
  assert p.locator('nav button:visible').count()==4
  assert not p.locator('nav [data-walk=Lainnya]').is_visible()
  if name!='Catat': target.tap()
 click('Selesai dan keluar dari contoh')
 click('Lanjut sebagai Tamu')
 click('Langsung mulai dengan Rp0')
 p.locator('.balance').wait_for()
 click('Sembunyikan jurnal')
 assert not p.locator('nav').is_visible()
 click('Tampilkan jurnal')
 p.wait_for_function("()=>document.documentElement.classList.contains('nativeBar')")
 def test_press(selector,inset):
  button=p.locator(selector)
  button.scroll_into_view_if_needed()
  r=button.bounding_box()
  p.mouse.move(r['x']+20,r['y']+20)
  p.mouse.down()
  p.wait_for_timeout(300)
  result=button.evaluate("""b=>{
   const style=getComputedStyle(b), parent=b.parentElement
   if(b.matches('.daily') && ['top','bottom','left','right'].some(k=>Math.abs(b.getBoundingClientRect()[k]-parent.getBoundingClientRect()[k])>0.1))throw Error('Card bounds mismatch')
   return [style.backgroundColor,parseFloat(style.borderRadius),
    parseFloat(getComputedStyle(parent).borderRadius),b.offsetWidth,parent.clientWidth]
  }""")
  p.mouse.move(1,1)
  p.mouse.up()
  bg,radius,outer,w,box=result
  assert radius==outer-inset and w==box-2*inset and bg!='rgba(0, 0, 0, 0)',result
  return bg
 daily=test_press('button.daily',0)
 go(3)
 assert test_press('.hubItem[aria-label="Tagihan"]',5)==daily
 go(0)
 for width,height,top,bottom,keyboard in [(320,568,20,0,216),(375,812,50,34,332),(390,844,59,34,336)]:
  for theme in ['light','dark']:
   p.emulate_media(color_scheme=theme)
   p.set_viewport_size(dict(width=width,height=height))
   p.evaluate("""([top,bottom])=>{
    const style=document.documentElement.style
    style.setProperty('--window-top',top+'px')
    style.setProperty('--window-bottom',bottom+'px')
   }""",[top,bottom])
   click('Transfer')
   p.locator('dialog summary').tap()
   note=p.locator('dialog input[name=note]')
   note.focus()
   # Simulate a keyboard reducing the visual viewport only.
   for inset in [0,keyboard,0]:
    p.evaluate("""inset=>{
     const v=visualViewport
     if(inset) Object.defineProperty(v,'height',{configurable:true,value:innerHeight-inset})
     else delete v.height
     v.dispatchEvent(new Event('resize'))
    }""",inset)
    p.wait_for_function("""([top,bottom,inset])=>{
     const dialog=document.querySelector('dialog[open]')
     const save=dialog.querySelector('form .primary'), r=save.getBoundingClientRect()
     const fields=dialog.querySelector('.entryFields').getBoundingClientRect()
     const note=dialog.querySelector('[name=note]'), n=note.getBoundingClientRect()
     return note===document.activeElement && dialog.getBoundingClientRect().top>=top-1
      && (inset || dialog.querySelector("[name=date]").getBoundingClientRect().top>=fields.top-1)
      && n.top>=fields.top-1 && n.bottom<=fields.bottom+1 && fields.bottom+6<=r.top
      && r.bottom<=innerHeight-Math.max(inset,bottom)+1 && r.left>=0 && r.right<=innerWidth
      && save.textContent.startsWith('Simpan')
      && save.contains(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2))
    }""",arg=[top,bottom,inset])
   p.keyboard.press('Escape')
   p.locator('dialog').wait_for(state='detached')
 print('Tour, pressed cards, transfer fields and submit clearance OK')
 go(13)
 for city,zone in [('Makassar','WITA'),('Jayapura','WIT'),('Jakarta','WIB')]:
  p.locator('main .row').first.tap()
  p.locator('dialog [name=zone]').select_option('Asia/'+city)
  p.locator('dialog input[name=name]').fill('Demo')
  p.locator('dialog .primary').tap()
  p.locator('dialog').wait_for(state='detached')
  p.reload()
  go(13)
  assert zone+' · '+city in p.locator('main .row').first.inner_text()
  go(0)
  click('Uang masuk')
  expected=p.evaluate("city=>new Intl.DateTimeFormat('sv-SE',{timeZone:'Asia/'+city}).format(new Date())",city)
  assert p.locator('dialog [name=date]').input_value()==expected
  p.keyboard.press('Escape')
  go(13)
 print('Timezone labels, profile persistence and default transaction dates OK')
 p.set_viewport_size(dict(width=375,height=812))
 go(0)
 click('Uang masuk')
 p.locator('dialog input[name=a]').fill('5000000')
 p.locator('dialog .primary').tap()
 p.locator('dialog form').wait_for(state='detached')
 p.reload()
 p.locator('.balance').wait_for()
 assert '5.000.000' in p.locator('.balance').inner_text()
 click('Sakoo, buka Lainnya')
 assert p.evaluate("calls.includes('more')")
 p.evaluate('window.sakTab(2)')
 p.locator('dialog input[name=a]').wait_for()
 p.keyboard.press('Escape')
 for width,height in [(320,568),(390,844),(375,812)]:
  p.set_viewport_size(dict(width=width,height=height))
  for i in [0,1,3,10,11,12,13,15,16]:
   go(i)
   assert p.evaluate("document.querySelector('.menuBrand').getBoundingClientRect().top>=50")
  print('layout OK',width,flush=True)
 go(13)
 click('Pakai Face ID saja')
 click('Buat Face ID')
 click('Verifikasi Face ID')
 recovery=p.locator('.recoveryCode').inner_text()
 p.locator('[name=saved]').check()
 submit()
 done()
 p.reload()
 p.locator('.appGate').wait_for()
 p.evaluate("window.sakAuthenticate()")
 done()
 p.locator('main').wait_for()
 assert p.evaluate("calls.filter(c=>c==='read').length===1")
 p.evaluate("sessionStorage.cancel='yes'")
 p.reload()
 p.locator('.appGate').wait_for()
 p.evaluate("window.sakAuthenticate()")
 p.locator('.appGate [role=alert]').wait_for()
 assert not p.locator('main:visible').count()
 p.evaluate('delete sessionStorage.cancel')
 click('Buka dengan Face ID')
 done()
 click('Tambahkan PIN')
 submit('853209','853209')
 done()
 if upgrade:
  assert p.evaluate("performance.getEntriesByType('resource').some(r=>r.name.endsWith('/cloud.js'))")
  p.unroute("**/cloud.js")
 p.reload()
 p.locator('.appGate').wait_for()
 submit('853209')
 done()
 p.locator('main').wait_for()
 go(0)
 p.locator('.balance').wait_for()
 assert '5.000.000' in p.locator('.balance').inner_text()
 click('Kunci Sakoo')
 click('Lupa PIN?')
 submit(recovery)
 p.locator('[name=nextPin]').wait_for()
 submit('629305','629305')
 assert p.locator('.recoveryCode').inner_text()!=recovery
 p.locator('[name=saved]').check()
 submit()
 done()
 p.reload()
 p.locator('.appGate').wait_for()
 submit('629305')
 done()
 p.locator('html.nativeBar main').wait_for()
 go(1)
 p.locator('.ledgerLine').nth(1).wait_for()
 assert p.locator('.ledgerLine').count()==2  # Saldo awal + pemasukan
 print('PIN, recovery and replacement PIN OK, Build 12 upgrade:',upgrade)
 p.reload()
 p.locator('.appGate').wait_for()
 p.evaluate('window.sakAuthenticate()')
 done()
 p.locator('main').wait_for()
 go(0)
 assert '5.000.000' in p.locator('.balance').inner_text()
 assert not errors,errors
 print("Automatic biometric entry, cancellation, retry, PIN + biometrics and balance OK")

 # Lazy export libraries must not mount the legacy web app or replace the iOS gate.
 go(11)
 p.evaluate("window.reportPage=document.querySelector('.journalExport')")
 def password():
  modal=p.locator('dialog.sakPassword')
  modal.wait_for()
  for field in modal.locator('input[type=password]').all():field.fill('test-only-export-112')
  modal.locator('form button').tap()
  modal.wait_for(state='detached',timeout=20000)
 for protected in [False,True]:
  p.locator('.journalLock input').set_checked(protected)
  for fmt,ext in [('PDF','pdf'),('Word','docx'),('Excel','xlsx'),('CSV','csv')]:
   export=p.get_by_role('button',name='Ekspor '+fmt,exact=True)
   if protected and fmt=='CSV':
    assert export.is_disabled()
    continue
   n=p.evaluate('exportsSent.length')
   export.tap()
   if protected:password()
   p.wait_for_function('n=>exportsSent.length===n+1',arg=n)
   filename,size=p.evaluate("exportsSent.at(-1)")
   assert filename.endswith('.'+ext) and size>100
   p.wait_for_timeout(220)
   assert p.evaluate("reportPage.isConnected && !document.querySelector('.appGate')"),fmt
   assert p.locator('.menuBrand').is_visible()
  print('Native journal still active after export, password',protected)
 go(15)
 click('Unduh cadangan')
 password()
 assert p.evaluate("exportsSent.at(-1)[0].endsWith('.json')")
 go(0)
 assert '5.000.000' in p.locator('.balance').inner_text()
 click('Kunci Sakoo')
 p.locator('.appGate').wait_for()
 assert 'Face ID' in p.locator('.appGate').inner_text()
 p.evaluate('window.sakAuthenticate()')
 done()
 p.locator('.balance').wait_for()
 assert not errors,errors
 print('Backup, re-lock and native unlock after export OK')
