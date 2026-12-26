"""Test account controls with a simulated native bridge. Serve ios/Web on localhost:4971."""
import os
import shutil
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path=os.getenv("CHROMIUM_PATH") or shutil.which("chromium"))
    p=b.new_page(viewport=dict(width=375,height=812),is_mobile=True,has_touch=True)
    p.set_default_timeout(10000)
    errors=[]
    p.on('pageerror',lambda e:errors.append(str(e)))
    p.on("dialog",lambda dialog:dialog.accept())
    p.add_init_script("""
    let status={configured:true}, offline=false
    window.ops=[];window.file=null
    window.webkit={messageHandlers:{sakoo:{postMessage:async msg=>{
      if(msg.action==='updates')return {build:13,current:12}; if(msg.action==='share')window.file=atob(msg.data); if(msg.action!=='google')return true
      ops.push(msg.op)
      switch(msg.op){
        case 'status':await new Promise(resolve=>setTimeout(resolve,150));break
        case 'login':status.email='test@example.invalid';break
        case 'authorize':status.drive=true;break
        case 'enable':case 'upload':
          if(offline)return {error:'Offline'}
          if(!JSON.parse(msg.body).sha256) throw Error('No archive')
          status.auto=true;status.rev=msg.rev;status.last=Date.now()/1000;break
        case 'list':return {files:window.file?[{id:'abc',modifiedTime:new Date().toISOString()}]:[]}
        case 'download':return {archive:window.file}
        case 'stop':status.auto=false;break
        case 'logout':status={configured:true}
      }
      return {...status}
    }}}}
    """)
    p.goto(os.getenv("SAKOO_TEST_URL","http://localhost:4971"))
    def click(name):p.get_by_role('button',name=name,exact=True).last.tap()
    def go(i):
        p.wait_for_function("()=>document.documentElement.classList.contains('nativeBar') && !document.querySelector('dialog[open]')")
        p.evaluate("i=>window.sakTab(i)",i)
        p.wait_for_function('i=>location.hash==="#"+i',arg=i)
    p.evaluate("window.dispatchEvent(new Event('pageshow'))")
    p.wait_for_timeout(300)
    assert p.evaluate("ops.filter(op=>op==='status').length") == 1
    click("Lewati tur")
    click("Masuk dengan Google")
    click("Mulai catat uang")
    click("Langsung mulai dengan Rp0")
    p.locator('.balance').wait_for()
    go(15)
    click("Izinkan folder Sakoo di Drive")
    click("Aktifkan backup otomatis")
    for f in p.locator('.sakPassword input[type=password]').all(): f.fill("demo-passphrase")
    click("Enkripsi dan aktifkan")
    click("Lihat cadangan Drive")
    p.get_by_text("Belum ada cadangan di akun ini.").wait_for()
    go(0)
    p.context.set_offline(True)
    click('Uang masuk')
    p.locator('dialog [name=a]').fill('12000')
    p.locator('dialog .primary').tap()
    click('Urungkan transaksi')
    p.get_by_text("Perubahan dibatalkan",exact=True).wait_for()
    assert '12.000' not in p.locator('.balance').inner_text()
    click('Uang masuk')
    p.locator('dialog [name=a]').fill('12000')
    p.locator('dialog .primary').tap()
    go(1)
    p.locator('input[type=search]').fill('Rp12.000')
    assert '12.000' in p.locator('.historyTotals').inner_text()
    p.locator(".ledgerLine button").first.tap()
    click("Hapus")
    p.locator(".ledgerLine button").first.wait_for(state="detached")
    click("Urungkan transaksi")
    p.locator(".ledgerLine button").first.wait_for()
    p.wait_for_timeout(5200)
    assert not p.evaluate("ops.includes('upload')")
    p.context.set_offline(False)
    p.wait_for_function("()=>ops.includes('upload')")
    p.locator("input[type=search]").fill("")
    p.locator(".ledgerLine").nth(1).wait_for()
    assert p.locator(".ledgerLine").count()==2  # Saldo awal + pemasukan
    go(15)
    click('Unduh cadangan')
    for f in p.locator('.sakPassword input[type=password]').all(): f.fill("demo-passphrase")
    click("Enkripsi dan unduh")
    p.locator('.sakPassword').wait_for(state="detached")
    # Make the live journal differ from the encrypted archive.
    go(0)
    click('Uang masuk')
    p.locator('dialog [name=a]').fill('3000')
    p.locator('dialog .primary').tap()
    go(1)
    p.locator('.ledgerLine').nth(2).wait_for()
    go(0)
    assert '15.000' in p.locator('.balance').inner_text()
    go(15)
    click("Lihat cadangan Drive")
    p.locator('.cloudPanel button').filter(has_text="Periksa ").first.tap()
    p.locator('.sakPassword [name=pass]').fill('wrong-password')
    click('Buka cadangan')
    p.locator('.sakPassword [role=alert]').wait_for()
    p.locator('.sakPassword [name=pass]').fill('demo-passphrase')
    click('Buka cadangan')
    p.get_by_text('Periksa cadangan',exact=True).wait_for()
    preview=p.get_by_text('Periksa cadangan',exact=True).locator('..').inner_text()
    assert '2 catatan' in preview and '12.000' in preview,preview
    click('Cadangkan lalu ganti')
    p.locator('.sakPassword').wait_for()
    for f in p.locator('.sakPassword input[type=password]').all(): f.fill("safety-test-only")
    p.locator('.sakPassword form button').tap()
    p.get_by_text('Periksa cadangan',exact=True).wait_for(state='detached')
    go(15)
    click('Matikan backup otomatis')
    click('Keluar dari Google')
    p.get_by_text('Mode Tamu',exact=True).wait_for()
    go(0)
    assert '12.000' in p.locator('.balance').inner_text()
    go(13)
    click("Periksa pembaruan")
    p.get_by_text("Versi baru tersedia",exact=True).wait_for()
    p.locator(".releaseOptions input").first.check()
    p.reload()
    click("Tampilkan jurnal")
    go(0)
    p.locator('.balance').wait_for()
    assert '12.000' in p.locator('.balance').inner_text()
    go(1)
    p.locator('.ledgerLine').first.wait_for()
    assert p.locator('.ledgerLine').count()==2
    print("Encrypted restore persisted: initial balance + 1 transaction, Rp12.000")
    assert not errors,errors
    print(p.evaluate('ops'))
