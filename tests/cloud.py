"""Test account controls with a simulated native bridge. Serve ios/Web on localhost:4971."""
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path='/usr/bin/chromium')
    p=b.new_page(viewport=dict(width=375,height=812),is_mobile=True,has_touch=True)
    p.set_default_timeout(10000)
    errors=[]
    p.on('pageerror',lambda e:errors.append(str(e)))
    p.on("dialog",lambda dialog:dialog.accept())
    p.add_init_script("""
    let status={configured:true}, offline=false
    window.ops=[];window.file=null
    window.webkit={messageHandlers:{sakoo:{postMessage:async msg=>{
      if(msg.action==='share')window.file=atob(msg.data); if(msg.action!=='google')return true
      ops.push(msg.op)
      switch(msg.op){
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
    p.goto("http://localhost:4971")
    def click(name):p.get_by_role('button',name=name,exact=True).last.tap()
    def go(i):
        p.evaluate("i=>window.sakTab(i)",i)
        p.wait_for_function('i=>location.hash==="#"+i',arg=i)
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
    click('Uang masuk')
    p.locator('dialog [name=a]').fill('12000')
    p.locator('dialog .primary').tap()
    p.wait_for_function("()=>ops.includes('upload')")
    go(15)
    click('Unduh cadangan')
    for f in p.locator('.sakPassword input[type=password]').all(): f.fill("demo-passphrase")
    click("Enkripsi dan unduh")
    p.locator('.sakPassword').wait_for(state="detached")
    click("Lihat cadangan Drive")
    p.locator('.cloudPanel button').filter(has_text="Periksa ").first.tap()
    p.locator('.sakPassword [name=pass]').fill('wrong-password')
    click('Buka cadangan')
    p.locator('.sakPassword [role=alert]').wait_for()
    p.locator('.sakPassword [name=pass]').fill('demo-passphrase')
    click('Buka cadangan')
    p.get_by_text('Periksa cadangan',exact=True).wait_for()
    click("Batal")
    click('Matikan backup otomatis')
    click('Keluar dari Google')
    p.get_by_text('Mode Tamu',exact=True).wait_for()
    go(0)
    assert '12.000' in p.locator('.balance').inner_text()
    assert not errors,errors
    print(p.evaluate('ops'))
