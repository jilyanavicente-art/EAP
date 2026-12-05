(() => {
  const CLUBS = [
    ["sslg","SSLG"],["bkd","Barkada Kontra Droga"],["boy-scouts","Boy Scouts"],
    ["campus-journalism","Campus Journalism"],["literacy-english","Literacy English"],
    ["filipino","Filipino Club"],["kabayani","Kabayani Club"],["math","Math Club"],
    ["red-cross-youth","Red Cross Youth"],["science","Science Club"],["yeso","Y.E.S.O."],
    ["youth-chorus","Youth Chorus"]
  ];
  const APPROVAL_CLUBS = ["campus-journalism","youth-chorus"];
  const ready = window.supabase && window.SUPABASE_URL && !window.SUPABASE_URL.startsWith("YOUR_") &&
    window.SUPABASE_ANON_KEY && !window.SUPABASE_ANON_KEY.startsWith("YOUR_");
  const db = ready ? window.supabase.createClient(window.SUPABASE_URL, window.SUPABASE_ANON_KEY) : null;
  const $ = (s, r=document) => r.querySelector(s);
  const $$ = (s, r=document) => [...r.querySelectorAll(s)];
  const escapeHTML = v => String(v ?? "").replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
  const clubName = slug => (CLUBS.find(c=>c[0]===slug)||[slug,slug])[1];
  const positionRank = position => {const p=String(position||'').toLowerCase();const fixed=['president','vice president','secretary','assistant secretary','treasurer','assistant treasurer','auditor','public information officer','p.i.o','protocol officer','peace officer','quarter master','quartermaster','cheerleader'];const i=fixed.indexOf(p);if(i>=0)return i;const grade=p.match(/grade\s*(\d+)/);if(grade)return 100+Number(grade[1]);return 200;};

  const msg = (form, text, error=false) => { const el=$(".form-message",form); if(el){el.textContent=text;el.classList.toggle("error",error);} };
  const setupSelects = () => $$('select[name="club"]').forEach(sel => {
    sel.innerHTML = '<option value="">Choose a club</option>' + CLUBS.map(([v,n])=>`<option value="${v}">${escapeHTML(n)}</option>`).join("");
  });
  const configWarning = () => `<div class="notice">The database is not connected yet. Add your Supabase project URL and publishable key in <code>js/supabase-config.js</code>, then reload this page.</div>`;

  async function publicRegistration() {
    const forms=$$(".club-registration-form");
    for(const form of forms) {
      const slug=form.dataset.club, status=$("[data-registration-status]",form.parentElement);
      if(!db){ status.innerHTML=configWarning(); form.hidden=true; continue; }
      const {data:club,error}=await db.from("clubs").select("is_open").eq("slug",slug).maybeSingle();
      if(error || !club){status.textContent="Registration availability could not be checked. Please try again later.";form.hidden=true;continue;}
      if(!club.is_open){status.textContent="Registration is currently closed for this club.";form.hidden=true;continue;}
      status.textContent=APPROVAL_CLUBS.includes(slug) ? "Registration is open. Your application will remain pending until reviewed by the admin." : "Registration is open. Submit the form to join this club.";
      form.addEventListener("submit",async e=>{
        e.preventDefault(); const fd=new FormData(form);
        const payload={club_slug:slug,student_name:fd.get("student_name").trim(),section:fd.get("section").trim(),email:fd.get("email").trim().toLowerCase(),status:APPROVAL_CLUBS.includes(slug)?"pending":"approved",source:"public"};
        if(slug==="youth-chorus") payload.voice_part=fd.get("voice_part");
        const button=$('button[type="submit"]',form);button.disabled=true;
        const {error}=await db.from("registrations").insert(payload);
        button.disabled=false;
        if(error){msg(form,error.code==="23505"?"This email is already registered for this club.":"Unable to submit registration. Please check your details and try again.",true);return;}
        form.reset();msg(form,payload.status==="pending"?"Application submitted. Please wait for admin approval.":"Registration submitted successfully.");
      });
    }
  }

  const CLUB_LOGOS = {
    "sslg":"sslg.jpg","bkd":"bkd.jpg","boy-scouts":"boy-scouts.jpg",
    "campus-journalism":"campus-journalism.jpg","literacy-english":"english.jpg",
    "filipino":"filipino.jpg","kabayani":"kabayani.jpg","math":"math.jpg",
    "red-cross-youth":"red-cross-youth.jpg","science":"science.jpg",
    "yeso":"yeso.jpg","youth-chorus":"youth-chorus.jpg"
  };
  const assetPrefix = () => location.pathname.includes("/club-details/") ? "../" : "";
  const imageSrc = value => /^(https?:|data:|\/)/i.test(String(value||"")) ? String(value) : assetPrefix()+String(value||"");
  const accomplishmentImages = item => Array.isArray(item.image_urls) && item.image_urls.length
    ? item.image_urls.slice(0,3) : (item.image_url ? [item.image_url] : []);
  const accomplishmentPaths = item => Array.isArray(item.storage_paths) && item.storage_paths.length
    ? item.storage_paths : (item.storage_path ? [item.storage_path] : []);
  async function uploadAccomplishmentImages(files) {
    const uploaded=[];
    for (const file of files) {
      const ext=(file.name.split(".").pop()||"jpg").toLowerCase().replace(/[^a-z0-9]/g,"")||"jpg";
      const path=`accomplishments/${crypto.randomUUID()}.${ext}`;
      const result=await db.storage.from("accomplishment-images").upload(path,file,{upsert:false});
      if(result.error){
        if(uploaded.length) await db.storage.from("accomplishment-images").remove(uploaded.map(x=>x.path));
        throw new Error(result.error.message);
      }
      const {data}=db.storage.from("accomplishment-images").getPublicUrl(path);
      uploaded.push({path,url:data.publicUrl});
    }
    return uploaded;
  }
  function ensureAccomplishmentModal(){
    let modal=$("#accomplishment-detail-modal");
    if(modal)return modal;
    modal=document.createElement("div");
    modal.id="accomplishment-detail-modal";
    modal.className="detail-modal";
    modal.hidden=true;
    modal.innerHTML=`<div class="detail-modal-backdrop" data-modal-close></div>
      <section class="detail-modal-panel" role="dialog" aria-modal="true" aria-labelledby="accomplishment-modal-title">
        <button class="detail-modal-close" type="button" aria-label="Close" data-modal-close>&times;</button>
        <div class="detail-modal-gallery" id="accomplishment-modal-gallery"></div>
        <div class="detail-modal-body"><span class="club-tag" id="accomplishment-modal-club"></span>
        <h2 id="accomplishment-modal-title"></h2><p class="event-date" id="accomplishment-modal-date"></p>
        <p id="accomplishment-modal-description"></p></div>
      </section>`;
    document.body.appendChild(modal);
    modal.querySelectorAll("[data-modal-close]").forEach(el=>el.addEventListener("click",()=>{modal.hidden=true;document.body.classList.remove("modal-open");}));
    document.addEventListener("keydown",e=>{if(e.key==="Escape"&&!modal.hidden){modal.hidden=true;document.body.classList.remove("modal-open");}});
    return modal;
  }
  function showAccomplishmentDetails(a){
    const modal=ensureAccomplishmentModal();
    const gallery=$("#accomplishment-modal-gallery",modal);
    gallery.innerHTML=accomplishmentImages(a).map((src,index)=>`<img class="detail-modal-image" src="${escapeHTML(imageSrc(src))}" alt="${escapeHTML(a.title)} photo ${index+1}">`).join("");
    $("#accomplishment-modal-club",modal).textContent=clubName(a.club_slug);
    $("#accomplishment-modal-title",modal).textContent=a.title;
    $("#accomplishment-modal-date",modal).textContent=a.event_date;
    $("#accomplishment-modal-description",modal).textContent=a.description;
    modal.hidden=false;document.body.classList.add("modal-open");
  }
  function accomplishmentCards(rows, compact=false){
    const prefix=assetPrefix();
    return rows.map(a=>{
      const logo=CLUB_LOGOS[a.club_slug];
      return `<article class="card accomplishment-card">
        <div class="accomplishment-brand"><img src="${prefix}assets/${logo||"school-logo.jpg"}" alt="${escapeHTML(clubName(a.club_slug))} logo"><span>${escapeHTML(clubName(a.club_slug))}</span></div>
        <div class="accomplishment-photo-gallery">${accomplishmentImages(a).map((src,index)=>`<img class="accomplishment-photo" src="${escapeHTML(imageSrc(src))}" alt="${escapeHTML(a.title)} photo ${index+1}">`).join("")}</div>
        <div class="accomplishment-content"><h3>${escapeHTML(a.title)}</h3>
        <p class="event-date">${escapeHTML(a.event_date)}</p>
        ${compact?`<p>${escapeHTML(a.description)}</p>`:`<p>${escapeHTML(a.description.slice(0,130))}${a.description.length>130?"…":""}</p>`}
        <button type="button" class="btn view-accomplishment" data-accomplishment-id="${escapeHTML(a.id)}">View Details</button></div></article>`;
    }).join("");
  }
  function bindAccomplishmentDetails(rows,host){
    $$(".view-accomplishment",host).forEach(button=>button.addEventListener("click",()=>{
      const item=rows.find(a=>String(a.id)===button.dataset.accomplishmentId);
      if(item)showAccomplishmentDetails(item);
    }));
  }
  async function publicAccomplishments(){
    const host=$("#accomplishment-list")||$("#club-accomplishment-list"); if(!host)return;
    if(!db){host.innerHTML=configWarning();return;}
    let query=db.from("accomplishments").select("*").order("event_date",{ascending:false});
    if(host.dataset.club)query=query.eq("club_slug",host.dataset.club);
    const {data,error}=await query;
    if(error){host.textContent="Unable to load accomplishments.";return;}
    if(!data.length){host.innerHTML='<p class="notice">No accomplishments have been posted yet. Please check back soon.</p>';return;}
    host.innerHTML=accomplishmentCards(data,Boolean(host.dataset.club));
    bindAccomplishmentDetails(data,host);
  }

  async function publicClubOfficers(){
    const host=$("#club-officer-list");if(!host)return;
    const slug=host.dataset.club;
    if(!db){host.innerHTML=configWarning();return;}
    const {data,error}=await db.from("officers").select("*").eq("club_slug",slug);
    if(data)data.sort((a,b)=>positionRank(a.position)-positionRank(b.position)||String(a.position).localeCompare(String(b.position)));
    if(error){host.textContent="Unable to load club officers.";return;}
    if(!data.length){host.innerHTML='<p class="notice">No officers have been added for this club yet.</p>';return;}
    host.innerHTML=data.map(o=>`<article class="officer officer-dynamic"><img class="officer-photo-img" src="${escapeHTML(imageSrc(o.image_url))}" alt="${escapeHTML(o.officer_name)}"><h4>${escapeHTML(o.officer_name)}</h4><p>${escapeHTML(o.position)}</p></article>`).join("");
  }

  async function publicAnnouncements(){
    const host=$("#public-announcements");if(!host)return;
    if(!db){host.innerHTML=configWarning();return;}
    const {data,error}=await db.from("announcements").select("*").order("posted_date",{ascending:false}).limit(6);
    if(error){host.textContent="Unable to load announcements.";return;}
    if(!data.length){host.innerHTML='<p class="notice">There are no announcements at the moment.</p>';return;}
    host.innerHTML=data.map(a=>`<article class="card"><span class="event-date">${escapeHTML(a.posted_date)}</span><h3>${escapeHTML(a.title)}</h3><p>${escapeHTML(a.body)}</p></article>`).join("");
  }

  async function adminInit(){
    const login=$("#admin-login"), panel=$("#admin-panel"); if(!login||!panel)return;
    if(!db){login.insertAdjacentHTML("beforeend",configWarning());return;}
    setupSelects();
    const check=async()=>{
      const {data:{session}}=await db.auth.getSession();
      if(!session){login.hidden=false;panel.hidden=true;return;}
      const {data:admin}=await db.from("admin_users").select("user_id").eq("user_id",session.user.id).maybeSingle();
      if(!admin){await db.auth.signOut();login.hidden=false;panel.hidden=true;msg($("#admin-login-form"),"This account is not authorized as an administrator.",true);return;}
      login.hidden=true;panel.hidden=false;await loadAdminData();
    };
    $("#admin-login-form").addEventListener("submit",async e=>{
      e.preventDefault();const f=e.currentTarget,fd=new FormData(f);
      const {error}=await db.auth.signInWithPassword({email:fd.get("email"),password:fd.get("password")});
      if(error){msg(f,"Invalid login or account not authorized.",true);return;}msg(f,"");await check();
    });
    $("#admin-logout").addEventListener("click",async()=>{await db.auth.signOut();await check();});
    await check();
    $$(".admin-tab").forEach(b=>b.addEventListener("click",()=>{
      $$(".admin-tab").forEach(x=>x.classList.toggle("active",x===b));
      $$(".admin-section").forEach(x=>x.classList.toggle("active",x.id==="tab-"+b.dataset.tab));
    }));
    $("#officer-form").addEventListener("submit",saveOfficer);
    const accountForm=$("#club-account-form"); if(accountForm){setupAccountClubSelect();accountForm.addEventListener("submit",saveClubAccount);}
    $("#officer-filter").addEventListener("change",loadAdminOfficers);
    $("#accomplishment-form").addEventListener("submit",saveAccomplishment);
    const achievementImageInput=$("#accomplishment-images-input");
    if(achievementImageInput){
      achievementImageInput.addEventListener("change",()=>{
        const files=Array.from(achievementImageInput.files||[]);
        const count=$("#accomplishment-image-count");
        const preview=$("#accomplishment-image-preview");
        if(count) count.textContent=files.length>3
          ? `You selected ${files.length} pictures. Maximum is 3; please choose again.`
          : `${files.length} of 3 pictures selected.`;
        if(preview) preview.innerHTML=files.slice(0,3).map(file=>`<span class="admin-accomplishment-thumb-wrap"><img class="admin-accomplishment-thumb" src="${URL.createObjectURL(file)}" alt="Selected picture preview"></span>`).join("");
        if(files.length>3) achievementImageInput.setCustomValidity("Please select no more than 3 pictures.");
        else achievementImageInput.setCustomValidity("");
      });
    }
    $("#announcement-form").addEventListener("submit",saveAnnouncement);
    $("#manual-member-form").addEventListener("submit",manualAdd);
  }

  async function loadAdminData(){
    await Promise.all([loadRegistrations(),loadAdminOfficers(),loadClubAccounts(),loadAccomplishments(),loadAnnouncements(),loadClubSettings()]);
  }
  function setupAccountClubSelect(){const select=$('#club-account-form select[name="club_slug"]');if(select)select.innerHTML='<option value="">Choose a club</option>'+CLUBS.map(([slug,name])=>`<option value="${slug}">${escapeHTML(name)}</option>`).join('');}
  async function saveClubAccount(e){e.preventDefault();const f=e.currentTarget,fd=new FormData(f);const uid=String(fd.get('user_id')).trim();if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(uid)){msg(f,'Please enter a valid Supabase Auth User UID.',true);return;}const {error}=await db.from('profiles').upsert({user_id:uid,full_name:String(fd.get('full_name')).trim(),club_slug:fd.get('club_slug'),role:'club_officer',officer_position:fd.get('officer_position'),is_active:true},{onConflict:'user_id'});if(error){msg(f,error.message,true);return;}f.reset();msg(f,'Club officer account assigned successfully.');await loadClubAccounts();}
  async function loadClubAccounts(){const host=$('#club-account-list');if(!host)return;const {data,error}=await db.from('profiles').select('user_id,full_name,club_slug,role,officer_position,is_active').eq('role','club_officer').order('club_slug').order('officer_position');if(error){host.textContent='Could not load officer accounts: '+error.message;return;}host.innerHTML=data.length?data.map(a=>`<div class="admin-list-item"><strong>${escapeHTML(a.full_name)}</strong><p>${escapeHTML(clubName(a.club_slug))} · ${escapeHTML(a.officer_position||'Officer')}</p><small>${escapeHTML(a.user_id)}</small><p><span class="status ${a.is_active?'approved':'rejected'}">${a.is_active?'Active':'Inactive'}</span></p><button class="mini-btn ${a.is_active?'reject':'approve'}" data-account-id="${escapeHTML(a.user_id)}" data-active="${a.is_active?'true':'false'}">${a.is_active?'Deactivate':'Reactivate'}</button></div>`).join(''):'<p class="small">No officer login accounts have been assigned yet.</p>';
    $$('[data-account-id]',host).forEach(b=>b.addEventListener('click',async()=>{const active=b.dataset.active!=='true';const {error}=await db.from('profiles').update({is_active:active}).eq('user_id',b.dataset.accountId);if(error){alert(error.message);return;}await loadClubAccounts();}));}

  async function loadRegistrations(){
    const host=$("#registration-groups");
    const {data,error}=await db.from("profiles").select("user_id,full_name,grade_level,section,lrn,contact_number,club_slug,created_at,is_active").eq("role","student").order("created_at",{ascending:false});
    if(error){host.textContent="Could not load student accounts. Run the student portal SQL migration first.";return;}
    host.innerHTML=CLUBS.map(([slug,name])=>{
      const rows=data.filter(r=>r.club_slug===slug);
      return `<div class="card registration-group"><h3>${escapeHTML(name)} <span>${rows.length} student account(s)</span></h3>${rows.length?`<div class="table-wrap"><table><thead><tr><th>Student Name</th><th>Grade</th><th>Section</th><th>LRN</th><th>Contact Number</th><th>Account</th></tr></thead><tbody>${rows.map(r=>`<tr><td>${escapeHTML(r.full_name)}</td><td>${escapeHTML(r.grade_level||"—")}</td><td>${escapeHTML(r.section||"—")}</td><td>${escapeHTML(r.lrn||"—")}</td><td>${escapeHTML(r.contact_number||"—")}</td><td><span class="status ${r.is_active===false?'rejected':'approved'}">${r.is_active===false?'Inactive':'Active'}</span><br><button class="mini-btn ${r.is_active===false?'approve':'reject'}" data-student-toggle="${escapeHTML(r.user_id)}" data-active="${r.is_active===false?'false':'true'}">${r.is_active===false?'Reactivate':'Deactivate'}</button></td></tr>`).join('')}</tbody></table></div>`:'<p class="small">No student accounts in this club yet.</p>'}</div>`;
    }).join("");
    $$('[data-student-toggle]',host).forEach(button=>button.addEventListener('click',async()=>{const next=button.dataset.active!=='true';const {error}=await db.from('profiles').update({is_active:next}).eq('user_id',button.dataset.studentToggle);if(error){alert(error.message);return;}await loadRegistrations();}));
  }
  async function saveOfficer(e){
    e.preventDefault();const f=e.currentTarget,fd=new FormData(f),file=fd.get("image");
    const button=$('button[type="submit"]',f);button.disabled=true;
    const ext=(file.name.split(".").pop()||"jpg").toLowerCase(),path=`officers/${crypto.randomUUID()}.${ext}`;
    const up=await db.storage.from("accomplishment-images").upload(path,file,{upsert:false});
    if(up.error){button.disabled=false;msg(f,"Photo upload failed: "+up.error.message,true);return;}
    const {data:publicUrl}=db.storage.from("accomplishment-images").getPublicUrl(path);
    const {error}=await db.from("officers").insert({club_slug:fd.get("club"),officer_name:fd.get("officer_name").trim(),position:fd.get("position").trim(),image_url:publicUrl.publicUrl,storage_path:path});
    button.disabled=false;if(error){msg(f,error.message,true);return;}f.reset();msg(f,"Officer added successfully.");await loadAdminOfficers();
  }
  async function loadAdminOfficers(){
    const host=$("#admin-officers");if(!host)return;
    const filter=$("#officer-filter");
    if(filter && !filter.options.length)filter.innerHTML='<option value="">All clubs</option>'+CLUBS.map(([v,n])=>`<option value="${v}">${escapeHTML(n)}</option>`).join("");
    let query=db.from("officers").select("*").order("club_slug").order("created_at");
    if(filter?.value)query=query.eq("club_slug",filter.value);
    const {data,error}=await query;
    if(error){host.textContent="Could not load club officers.";return;}
    data.sort((a,b)=>CLUBS.findIndex(c=>c[0]===a.club_slug)-CLUBS.findIndex(c=>c[0]===b.club_slug)||positionRank(a.position)-positionRank(b.position));
    host.innerHTML=data.length?data.map(o=>`<div class="admin-list-item officer-admin-item"><img src="${escapeHTML(o.image_url)}" alt=""><div><strong>${escapeHTML(o.officer_name)}</strong><p>${escapeHTML(o.position)} · ${escapeHTML(clubName(o.club_slug))}</p><button class="mini-btn approve" data-edit-officer="${o.id}" data-name="${escapeHTML(o.officer_name)}" data-position="${escapeHTML(o.position)}">Edit details</button><button class="mini-btn reject" data-delete-officer="${o.id}" data-path="${escapeHTML(o.storage_path||"")}">Delete</button></div></div>`).join(""):'<p class="small">No officers have been added yet.</p>';
    $$("[data-edit-officer]",host).forEach(b=>b.addEventListener("click",async()=>{
      const officer_name=prompt("Officer full name:",b.dataset.name);if(officer_name===null)return;
      const position=prompt("Officer position:",b.dataset.position);if(position===null)return;
      const {error}=await db.from("officers").update({officer_name:officer_name.trim(),position:position.trim()}).eq("id",b.dataset.editOfficer);
      if(error)alert(error.message);else await loadAdminOfficers();
    }));
    $$("[data-delete-officer]",host).forEach(b=>b.addEventListener("click",async()=>{
      if(!confirm("Remove this officer from the club?"))return;
      if(b.dataset.path)await db.storage.from("accomplishment-images").remove([b.dataset.path]);
      const {error}=await db.from("officers").delete().eq("id",b.dataset.deleteOfficer);
      if(error)alert(error.message);else await loadAdminOfficers();
    }));
  }

  async function saveAccomplishment(e){
    e.preventDefault();
    const f=e.currentTarget,fd=new FormData(f),imageInput=f.querySelector('input[name="images"]'),files=Array.from(imageInput?.files || []).filter(file=>file && file.size);
    const button=$('button[type="submit"]',f);
    if(!files.length){msg(f,"Please select at least one picture.",true);return;}
    if(files.length>3){msg(f,"You can upload a maximum of 3 pictures.",true);return;}
    if(files.some(file=>!file.type.startsWith("image/"))){msg(f,"Please select image files only.",true);return;}
    button.disabled=true;msg(f,"Uploading pictures...");
    let uploaded=[];
    try { uploaded=await uploadAccomplishmentImages(files); }
    catch(error){button.disabled=false;msg(f,"Image upload failed: "+error.message,true);return;}
    const urls=uploaded.map(x=>x.url),paths=uploaded.map(x=>x.path);
    const {error}=await db.from("accomplishments").insert({
      club_slug:fd.get("club"),title:fd.get("title").trim(),event_date:fd.get("event_date"),
      description:fd.get("description").trim(),image_url:urls[0],storage_path:paths[0],image_urls:urls,storage_paths:paths
    });
    button.disabled=false;
    if(error){await db.storage.from("accomplishment-images").remove(paths);msg(f,error.message,true);return;}
    f.reset();msg(f,"Achievement published with "+uploaded.length+" picture(s).");await loadAccomplishments();
  }
  async function loadAccomplishments(){
    const host=$("#admin-accomplishments");if(!host)return;
    const {data,error}=await db.from("accomplishments").select("*").order("event_date",{ascending:false});
    if(error){host.textContent="Could not load accomplishments.";return;}
    host.innerHTML=data.length?data.map(a=>`<div class="admin-list-item accomplishment-admin-item">
      <div class="admin-accomplishment-thumbnails">${accomplishmentImages(a).map((src,index)=>`<img class="admin-accomplishment-thumb" src="${escapeHTML(imageSrc(src))}" alt="Photo ${index+1}">`).join("")}</div>
      <div class="admin-accomplishment-info"><strong>${escapeHTML(a.title)}</strong><p>${escapeHTML(clubName(a.club_slug))} · ${escapeHTML(a.event_date)} · ${accomplishmentImages(a).length} picture(s)</p>
      <button class="mini-btn approve" data-edit-accomplishment="${escapeHTML(a.id)}">Edit details</button>
      <button class="mini-btn approve" data-change-accomplishment-image="${escapeHTML(a.id)}">Change pictures (max 3)</button>
      <button class="mini-btn reject" data-delete-accomplishment="${escapeHTML(a.id)}">Delete</button></div></div>`).join(""):'<p class="small">No accomplishments published yet.</p>';
    $$('[data-edit-accomplishment]',host).forEach(b=>b.addEventListener('click',async()=>{
      const item=data.find(a=>String(a.id)===b.dataset.editAccomplishment);if(!item)return;
      const title=prompt("Edit accomplishment title:",item.title);if(title===null)return;
      const event_date=prompt("Edit date (YYYY-MM-DD):",item.event_date);if(event_date===null)return;
      if(!/^\d{4}-\d{2}-\d{2}$/.test(event_date)){alert("Please enter the date in YYYY-MM-DD format.");return;}
      const description=prompt("Edit accomplishment details:",item.description);if(description===null)return;
      const {error}=await db.from("accomplishments").update({title:title.trim(),event_date,description:description.trim()}).eq("id",item.id);
      if(error)alert("Unable to update accomplishment: "+error.message);else await loadAccomplishments();
    }));
    $$('[data-change-accomplishment-image]',host).forEach(b=>b.addEventListener('click',()=>{
      const item=data.find(a=>String(a.id)===b.dataset.changeAccomplishmentImage);if(!item)return;
      const picker=document.createElement("input");picker.type="file";picker.accept="image/*";picker.multiple=true;picker.hidden=true;document.body.appendChild(picker);
      picker.addEventListener("change",async()=>{
        const files=[...(picker.files||[])];picker.remove();if(!files.length)return;
        if(files.length>3){alert("You can select a maximum of 3 pictures.");return;}
        if(files.some(file=>!file.type.startsWith("image/"))){alert("Please select image files only.");return;}
        b.disabled=true;
        let uploaded=[];
        try { uploaded=await uploadAccomplishmentImages(files); }
        catch(error){b.disabled=false;alert("Image upload failed: "+error.message);return;}
        const urls=uploaded.map(x=>x.url),paths=uploaded.map(x=>x.path);
        const {error}=await db.from("accomplishments").update({image_url:urls[0],storage_path:paths[0],image_urls:urls,storage_paths:paths}).eq("id",item.id);
        if(error){await db.storage.from("accomplishment-images").remove(paths);b.disabled=false;alert("Could not save the new pictures: "+error.message);return;}
        const oldPaths=accomplishmentPaths(item);
        if(oldPaths.length)await db.storage.from("accomplishment-images").remove(oldPaths);
        await loadAccomplishments();
      });
      picker.click();
    }));
    $$('[data-delete-accomplishment]',host).forEach(b=>b.addEventListener("click",async()=>{
      if(!confirm("Delete this accomplishment?"))return;
      const item=data.find(a=>String(a.id)===b.dataset.deleteAccomplishment);
      const {error}=await db.from("accomplishments").delete().eq("id",b.dataset.deleteAccomplishment);
      if(error){alert(error.message);return;}
      const paths=item?accomplishmentPaths(item):[];
      if(paths.length)await db.storage.from("accomplishment-images").remove(paths);
      await loadAccomplishments();
    }));
  }
  async function saveAnnouncement(e){
    e.preventDefault();const f=e.currentTarget,fd=new FormData(f);
    const {error}=await db.from("announcements").insert({title:fd.get("title").trim(),body:fd.get("body").trim(),posted_date:fd.get("posted_date")});
    if(error){msg(f,error.message,true);return;}f.reset();msg(f,"Announcement published.");await loadAnnouncements();
  }
  async function loadAnnouncements(){
    const host=$("#admin-announcements");if(!host)return;
    const {data,error}=await db.from("announcements").select("*").order("posted_date",{ascending:false});
    if(error){host.textContent="Could not load announcements.";return;}
    host.innerHTML=data.length?data.map(a=>`<div class="admin-list-item"><strong>${escapeHTML(a.title)}</strong><p>${escapeHTML(a.posted_date)}</p><p>${escapeHTML(a.body)}</p><button class="mini-btn approve" data-edit-announcement="${a.id}" data-title="${escapeHTML(a.title)}" data-date="${escapeHTML(a.posted_date)}" data-body="${escapeHTML(a.body)}">Edit</button><button class="mini-btn reject" data-delete-announcement="${a.id}">Delete</button></div>`).join(""):'<p class="small">No announcements posted yet.</p>';
    $$("[data-edit-announcement]",host).forEach(b=>b.addEventListener("click",async()=>{
      const title=prompt("Edit announcement title:",b.dataset.title);if(title===null)return;
      const posted_date=prompt("Edit date (YYYY-MM-DD):",b.dataset.date);if(posted_date===null)return;
      const body=prompt("Edit announcement details:",b.dataset.body);if(body===null)return;
      const {error}=await db.from("announcements").update({title:title.trim(),posted_date,body:body.trim()}).eq("id",b.dataset.editAnnouncement);
      if(error)alert(error.message);else await loadAnnouncements();
    }));
    $$("[data-delete-announcement]",host).forEach(b=>b.addEventListener("click",async()=>{if(confirm("Delete this announcement?")){const {error}=await db.from("announcements").delete().eq("id",b.dataset.deleteAnnouncement);if(error)alert(error.message);else loadAnnouncements();}}));
  }
  async function loadClubSettings(){
    const host=$("#club-settings-list");if(!host)return;
    const {data,error}=await db.from("clubs").select("*").order("name");
    if(error){host.textContent="Could not load club settings.";return;}
    host.innerHTML=data.map(c=>`<div class="setting-row"><div><strong>${escapeHTML(c.name)}</strong><small>${"Automatic activation after student sign-up"}</small></div><label class="switch"><input type="checkbox" data-club-toggle="${c.slug}" ${c.is_open?"checked":""}><span class="slider"></span><b>${c.is_open?"Open":"Closed"}</b></label></div>`).join("");
    $$("[data-club-toggle]",host).forEach(input=>input.addEventListener("change",async()=>{
      const {error}=await db.from("clubs").update({is_open:input.checked}).eq("slug",input.dataset.clubToggle);
      if(error){alert(error.message);input.checked=!input.checked;}input.nextElementSibling.nextElementSibling.textContent=input.checked?"Open":"Closed";
    }));
  }
  async function manualAdd(e){
    e.preventDefault();const f=e.currentTarget,fd=new FormData(f);
    const {error}=await db.from("registrations").insert({club_slug:fd.get("club"),student_name:fd.get("student_name").trim(),section:fd.get("section").trim(),email:fd.get("email").trim().toLowerCase(),status:"approved",source:"admin"});
    if(error){msg(f,error.message,true);return;}f.reset();msg(f,"Official member added.");await loadRegistrations();
  }
  document.addEventListener("DOMContentLoaded",()=>{publicRegistration();publicAccomplishments();publicAnnouncements();publicClubOfficers();adminInit();});
})();