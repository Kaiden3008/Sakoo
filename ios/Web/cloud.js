// The native layer holds Google credentials, the encryption password and all network access.
window.sakooCloud = function({React, jsx, bridge, archive, passwordDialog, readBackup}) {
  let account = {}, message = "", working = false, latest, timer, initialized = false;
  let failures = 0;
  const listeners = new Set();
  function notify() { for (const update of listeners) update(); }
  const locked = () => document.hidden || document.documentElement.hasAttribute("data-sak-locked");
  async function request(op, args = {}) {
    const result = await bridge("google",{op,email:account.email,...args});
    if (result.error) throw Error(result.error);
    return result;
  }
  function schedule() {
    clearTimeout(timer);
    if (!navigator.onLine || !latest || locked() || working || !account.auto || latest.rev === account.rev) return;
    timer = setTimeout(()=>run(()=>send("upload")),failures ? Math.min(300000,15000*2**failures) : 5000);
  }
  async function run(task) {
    if (working || locked()) return;
    working = true;
    message = "";
    notify();
    try { await task(); failures=0; }
    catch (err) { message=err.message || "Google tidak tersedia. Coba lagi."; failures++; }
    finally { working=false; notify(); schedule(); }
  }
  async function refresh() {
    try { account = await request("status"); initialized=true; }
    catch { message="Akun tidak tersedia. Jurnal lokal tetap bisa dipakai."; }
    notify();schedule();
  }
  function observe(book) {
    latest = book && !book.demo ? book : null;
    if(!initialized) refresh();
    else schedule();
  }
  function resume(){
    if(locked()) return;
    failures=0;
    if(!initialized && !working) refresh();
    else schedule();
    notify();
  }
  window.addEventListener("offline",()=>{clearTimeout(timer);notify()});
  window.addEventListener("online",resume);
  window.addEventListener("pageshow",resume);
  document.addEventListener("visibilitychange",resume);
  new MutationObserver(schedule).observe(document.documentElement,{attributes:true,attributeFilter:["data-sak-locked"]});
  async function send(op,password) {
    const book=latest;
    if(!book || book.demo || locked()) throw Error("Buka jurnal pribadi dahulu.");
    const body=await archive(book);
    if(locked() || latest !== book) throw Error("Jurnal berubah. Coba lagi.");
    account=await request(op,{body,rev:book.rev,password:password || ""});
  }
  async function disconnect(fromLogout=false) {
    if(working && !fromLogout) throw Error("Tunggu proses Google selesai.");
    if(account.email) account=await request("logout");
    message="";clearTimeout(timer);notify();
  }
  function Start({onClick}) {
    const [,update]=React.useReducer(x=>x+1,0);
    React.useEffect(()=>{listeners.add(update);return ()=>listeners.delete(update);},[]);
    return jsx("button",{className:"primary",onClick,disabled:working,children:account.email?"Mulai catat uang":"Lanjut sebagai Tamu"});
  }
  function Panel({welcome=false,review,openData}) {
    const [,update]=React.useReducer(x=>x+1,0);
    const [files,setFiles]=React.useState(null);
    React.useEffect(()=>{ listeners.add(update);return ()=>listeners.delete(update); },[]);
    const h=(tag,children,props={})=>jsx(tag,{children,...props});
    const button=(label,action)=>h("button",label,{type:"button",disabled:working,onClick:()=>run(action)});
    const login=async()=>{
      if(!account.configured) throw Error("OAuth belum dipasang. Gunakan mode Tamu atau instal build Google. Bundle ID iPhone ini "+(account.bundle||"app.sakoo.journal")+".");
      account=await request("login");
      message=welcome?"Terhubung. Mulai jurnal lokal lalu buka Data & cadangan untuk memulihkan Drive.":"Akun terhubung. Backup otomatis masih nonaktif.";
    };
    const logout=async()=>{
      if(confirm("Keluar dan hentikan backup? Jurnal lokal dan file di Drive tetap ada.")){
        await disconnect(true);setFiles(null);
        account=await request("status");
        message="Mode Tamu aktif.";
      }
    };
    const enable=()=>passwordDialog("drive",async(pass,active)=>{
      if(active()) await send("enable",pass);
      return true;
    });
    const restore=file=>async()=>{
      const {archive:text}=await request("download",{id:file.id});
      if(locked()) return;
      if(JSON.parse(text)?.format!=="Sakoo/v1/PBKDF2-SHA256/600000/AES-256-GCM") throw Error("Format cadangan Drive tidak valid.");
      const book=await readBackup(new Blob([text]));
      if(book && !locked()){setFiles(null);review(book);}
    };
    return h("section",[
      !welcome && h("h2",account.email?"Akun Google":"Mode Tamu"),
      account.email && h("p",account.email),
      !account.email && button("Masuk dengan Google",login),
      !welcome && !account.configured && account.bundle && h("small","Bundle ID · "+account.bundle),
      !welcome && !account.email && h("small","Jurnal tersimpan di iPhone. Hubungkan Google untuk memakai Drive."),
      !welcome && !review && account.email && button("Kelola cadangan Drive",openData),
      review && account.email && !account.drive && button("Izinkan folder Sakoo di Drive",async()=>{account=await request("authorize");}),
      review && account.drive && h("div",[
        h("small",account.auto?"Backup otomatis aktif. "+(latest?.rev!==account.rev?(navigator.onLine?"Perubahan menunggu unggahan.":"Offline. Backup dilanjutkan saat online."):"Semua perubahan tersimpan."):"Backup otomatis nonaktif. Password disimpan di Keychain iPhone ini saat diaktifkan. Simpan juga salinannya di tempat aman."),
        account.last>0 && h("small","Terakhir berhasil "+new Date(account.last*1000).toLocaleString("id-ID")),
        !account.auto && button("Aktifkan backup otomatis",enable),
        account.auto && button("Cadangkan sekarang",()=>send("upload")),
        account.auto && button("Matikan backup otomatis",async()=>{account=await request("stop");}),
        button("Lihat cadangan Drive",async()=>setFiles((await request("list")).files)),
        files && !files.length && h("small","Belum ada cadangan di akun ini."),
        files?.map(file=>button("Periksa "+new Date(file.modifiedTime).toLocaleString("id-ID"),restore(file)))
      ]),
      account.email && button("Keluar dari Google",logout),
      working && h("small","Memproses…"),
      message && h("small",message,{role:"status"})
    ],{className:"cloudPanel"});
  }
  return {Panel,Start,observe,disconnect};
};
