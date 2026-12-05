"use strict";

const $=id=>document.getElementById(id);
const names={pasan:"User",ash:"Ash",mystica:"Mystica",system:"Room"};
const shown=new Map();
const draft=[];
const audioExtensions=/\.(webm|ogg|opus|wav|m4a|mp3|mp4|flac)$/i;
const MiB=1024*1024;
let roomState,toastTimer,recorder,recordingTimer,recordingStarted,stream,uploading=false;

function toast(message){
 clearTimeout(toastTimer);
 $("toast").textContent=message;
 $("toast").hidden=false;
 toastTimer=setTimeout(()=>$("toast").hidden=true,6000);
}

function node(tag,{className,text}={}){
 const element=document.createElement(tag);
 if(className)element.className=className;
 if(text!==undefined)element.textContent=text;
 return element;
}

function attachmentNode(item){
 const card=node("div",{className:"attachment"});
 const url="/api/attachments/"+encodeURIComponent(item.id);
 const title=node("strong",{text:item.name});
 card.append(title);
 if(item.type?.startsWith("image/")){
  const image=node("img");
  image.src=url;image.alt=item.name;image.loading="lazy";
  card.append(image);
 }else if(item.type?.startsWith("audio/")){
  const audio=node("audio");
  audio.src=url;audio.controls=true;audio.preload="none";audio.setAttribute("aria-label",item.name);
  card.append(audio);
 }
 if(item.transcript){
  const details=node("details");
  details.append(node("summary",{text:"Transcript"}),node("p",{text:item.transcript}));
  card.append(details);
 }
 if(item.transcription)card.append(node("small",{text:item.transcription}));
 const download=node("a",{text:"Download · "+sizeLabel(item.size)});
 download.href=url+"?download";download.download=item.name;
 card.append(download);
 return card;
}

function messageNode(message){
 const role=Object.hasOwn(names,message.role)?message.role:"system";
 const entry=node("article",{className:"entry "+role});
 entry.dataset.messageId=message.id;
 const avatar=node("span",{className:"avatar",text:names[role][0]});
 avatar.setAttribute("aria-hidden","true");
 const body=node("div"),meta=node("div",{className:"entry-meta"});
 const time=node("time",{text:new Date(message.at).toLocaleTimeString([],{hour:"2-digit",minute:"2-digit"})});
 time.dateTime=message.at;
 meta.append(node("strong",{text:names[role]}),time);
 if(message.model)meta.append(node("span",{text:message.model}));
 body.append(meta);
 if(message.text)body.append(node("p",{className:"message-text",text:message.text}));
 if(message.attachments?.length){
  const attachments=node("div",{className:"entry-attachments"});
  attachments.append(...message.attachments.map(attachmentNode));
  body.append(attachments);
 }
 entry.append(avatar,body);
 return entry;
}

function renderMessages(messages){
 const timeline=$("timeline"),entries=$("entries");
 const follow=shown.size===0||timeline.scrollHeight-timeline.scrollTop-timeline.clientHeight<170;
 if(!messages.length&&roomState.total===0){
  shown.clear();
  entries.replaceChildren(node("p",{className:"empty",text:"Send a message, file, or voice note to start the conversation."}));
 }else{
  entries.querySelector(".empty")?.remove();
  for(const message of messages){
   if(shown.has(message.id))continue;
   shown.set(message.id,message);
   entries.append(messageNode(message));
  }
 }
 $("olderBtn").hidden=shown.size>=roomState.total;
 if(follow)timeline.scrollTop=timeline.scrollHeight;
}

function render(state){
 roomState=state;
 renderMessages(state.messages||[]);
 $("phase").textContent=state.busy?state.phase:state.auto?"Next: "+names[state.next]:"Ready";
 $("startBtn").disabled=state.auto;
 $("pauseBtn").disabled=!state.auto;
 $("voiceReplies").checked=state.voiceReplies;
 $("codexStatus").textContent=state.codexSignedIn?"Codex connected":"Sign in to Codex on Raksha";
 $("codexLed").classList.toggle("on",state.codexSignedIn);
 if(document.activeElement!==$("cadence")){
  $("cadence").value=state.cadence;
  $("cadenceLabel").value=state.cadence+"s";
 }
 if(state.error)toast(state.error);
}

async function api(path,data){
 const response=await fetch(path,data===undefined?undefined:{
  method:"POST",headers:{"content-type":"application/json"},body:JSON.stringify(data),
 });
 const value=await response.json();
 if(!response.ok)throw Error(value.error||"Request failed");
 return value;
}

async function health(){
 try{
  const state=await api("/api/health");
  $("ashLed").classList.toggle("on",state.ash);
  $("ashStatus").textContent=state.ash?"Connected to Raksha":"Ash is unavailable";
 }catch{$("ashStatus").textContent="Ash is unavailable";$("ashLed").classList.remove("on")}
}

async function loadEarlier(){
 const entries=$("entries"),timeline=$("timeline");
 const first=entries.firstElementChild?.dataset.messageId;
 if(!first)return;
 $("olderBtn").disabled=true;
 try{
  const page=await api("/api/history?before="+encodeURIComponent(first));
  const oldHeight=timeline.scrollHeight;
  const old=page.messages.filter(message=>!shown.has(message.id)).map(message=>{
   shown.set(message.id,message);
   return messageNode(message);
  });
  entries.prepend(...old);
  $("olderBtn").hidden=!page.hasMore;
  timeline.scrollTop+=timeline.scrollHeight-oldHeight;
 }catch(error){toast(error.message)}
 finally{$("olderBtn").disabled=false}
}

function sizeLabel(size){
 if(size<1024)return size+" B";
 if(size<MiB)return Math.round(size/1024)+" KB";
 return (size/MiB).toFixed(1)+" MB";
}

function updateDraft(){
 const container=$("pendingMedia");
 container.hidden=!draft.length;
 container.replaceChildren(...draft.map((item,index)=>{
  const chip=node("div",{className:"draft-file"});
  const remove=node("button",{text:"×"});
  remove.type="button";remove.disabled=uploading;
  remove.setAttribute("aria-label","Remove "+item.file.name);
  remove.addEventListener("click",()=>{
   if(item.url)URL.revokeObjectURL(item.url);
   draft.splice(index,1);updateDraft();
  });
  chip.append(node("span",{text:item.file.name}),remove);
  if(item.url){
   const audio=node("audio");
   audio.src=item.url;audio.controls=true;audio.preload="none";
   chip.append(audio);
  }
  return chip;
 }));
}

function addFile(file,kind,preview=false){
 if(!file.size||file.size>8*MiB)throw Error("Each file must be 8 MB or smaller.");
 if(draft.length>=4||draft.reduce((n,item)=>n+item.file.size,file.size)>16*MiB)throw Error("Attach up to four files and 16 MB per message.");
 draft.push({file,kind,url:preview?URL.createObjectURL(file):null});
 updateDraft();
}

function recordStatus(message){
 $("recordStatus").textContent=message;
 $("recordStatus").hidden=!message;
}

async function toggleRecording(){
 if(recorder?.state==="recording"){recorder.stop();return}
 if(!navigator.mediaDevices?.getUserMedia||!window.MediaRecorder){toast("This browser can’t record audio. You can attach a voice file.");return}
 $("recordBtn").disabled=true;
 try{
  stream=await navigator.mediaDevices.getUserMedia({audio:true});
  const chunks=[];
  const type=["audio/webm;codecs=opus","audio/ogg;codecs=opus","audio/mp4"].find(value=>MediaRecorder.isTypeSupported(value));
  const current=new MediaRecorder(stream,type?{mimeType:type}:undefined);
  recorder=current;
  current.addEventListener("dataavailable",event=>{if(event.data.size)chunks.push(event.data)});
  current.addEventListener("stop",()=>{
   clearInterval(recordingTimer);
   stream?.getTracks().forEach(track=>track.stop());
   stream=null;recorder=null;
   $("recordBtn").textContent="Record voice";
   $("recordBtn").setAttribute("aria-pressed","false");
   $("sendBtn").disabled=uploading;
   recordStatus("");
   try{
    const mime=chunks[0]?.type||current.mimeType;
    const extension=mime.includes("ogg")?"ogg":mime.includes("mp4")?"m4a":"webm";
    addFile(new File(chunks,"Voice note."+extension,{type:mime}),"voice",true);
    if($("recipient").value==="room")$("recipient").value=roomState?.codexSignedIn?"both":"ash";
   }catch(error){toast(error.message)}
  },{once:true});
  current.start(250);
  recordingStarted=Date.now();
  $("recordBtn").textContent="Stop recording";
  $("recordBtn").setAttribute("aria-pressed","true");
  $("sendBtn").disabled=true;
  recordStatus("Recording · 0:00");
  recordingTimer=setInterval(()=>{
   const elapsed=Math.floor((Date.now()-recordingStarted)/1000);
   if(elapsed>=120&&current.state==="recording"){current.stop();return}
   recordStatus("Recording · "+Math.floor(elapsed/60)+":"+String(elapsed%60).padStart(2,"0"));
  },200);
 }catch{
  stream?.getTracks().forEach(track=>track.stop());
  stream=null;recorder=null;
  toast("Microphone unavailable. Check the browser permission or attach a voice file.");
 }finally{$("recordBtn").disabled=false}
}

function serialize(item){
 return new Promise((resolve,reject)=>{
  const reader=new FileReader();
  reader.onload=()=>resolve({name:item.file.name,kind:item.kind,recorded:Boolean(item.url),base64:reader.result.split(",",2)[1]});
  reader.onerror=()=>reject(Error("Couldn’t read "+item.file.name));
  reader.readAsDataURL(item.file);
 });
}

$("attachBtn").addEventListener("click",()=>$("fileInput").click());
$("fileInput").addEventListener("change",event=>{
 for(const file of event.target.files){
  try{addFile(file,file.type.startsWith("audio/")&&audioExtensions.test(file.name)?"voice":"file")}
  catch(error){toast(error.message)}
 }
 event.target.value="";
});
$("recordBtn").addEventListener("click",toggleRecording);
$("olderBtn").addEventListener("click",loadEarlier);
$("composeForm").addEventListener("submit",async event=>{
 event.preventDefault();
 const text=$("messageInput").value.trim();
 if(uploading||recorder||(!text&&!draft.length))return;
 uploading=true;
 for(const id of ["sendBtn","attachBtn","recordBtn","messageInput","recipient"])$(id).disabled=true;
 $("sendBtn").textContent="Sending…";updateDraft();
 if(draft.some(item=>item.kind==="voice"))recordStatus("Saving and transcribing voice…");
 try{
  await api("/api/message",{text,recipient:$("recipient").value,attachments:await Promise.all(draft.map(serialize))});
  $("messageInput").value="";
  for(const item of draft)if(item.url)URL.revokeObjectURL(item.url);
  draft.length=0;
 }catch(error){toast(error.message)}
 finally{
  uploading=false;
  for(const id of ["sendBtn","attachBtn","recordBtn","messageInput","recipient"])$(id).disabled=false;
  $("sendBtn").textContent="Send";recordStatus("");updateDraft();$("messageInput").focus();
 }
});
$("messageInput").addEventListener("keydown",event=>{
 if(event.key==="Enter"&&!event.shiftKey&&!event.isComposing){event.preventDefault();$("composeForm").requestSubmit()}
});
$("cadence").addEventListener("input",()=>$("cadenceLabel").value=$("cadence").value+"s");
$("startBtn").addEventListener("click",async ()=>{
 try{await api("/api/control",{action:"start",cadence:Number($("cadence").value),first:$("first").value})}catch(error){toast(error.message)}
});
$("pauseBtn").addEventListener("click",async ()=>{
 try{await api("/api/control",{action:"pause"})}catch(error){toast(error.message)}
});
$("voiceReplies").addEventListener("change",async event=>{
 try{await api("/api/control",{action:"voice-replies",enabled:event.target.checked})}
 catch(error){event.target.checked=roomState?.voiceReplies;toast(error.message)}
});

const events=new EventSource("/api/events");
events.addEventListener("state",event=>render(JSON.parse(event.data)));
events.onopen=()=>$("connection").textContent="Local room";
events.onerror=()=>$("connection").textContent="Reconnecting…";
api("/api/state").then(state=>{if(!roomState)render(state)}).catch(error=>toast(error.message));
health();
setInterval(health,20000);
