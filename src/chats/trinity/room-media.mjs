import {execFile} from "node:child_process";
import {randomUUID} from "node:crypto";
import fs from "node:fs/promises";
import {createReadStream} from "node:fs";
import path from "node:path";
import os from "node:os";

export const MEDIA_LIMIT=8*1024*1024;
export const MESSAGE_MEDIA_LIMIT=16*1024*1024;
export const MAX_ATTACHMENTS=4;
const types=new Map(Object.entries({
 ".png":"image/png",".jpg":"image/jpeg",".jpeg":"image/jpeg",".gif":"image/gif",".webp":"image/webp",
 ".wav":"audio/wav",".ogg":"audio/ogg",".opus":"audio/ogg",".webm":"audio/webm",
 ".mp3":"audio/mpeg",".m4a":"audio/mp4",".flac":"audio/flac",".mp4":"audio/mp4",
}));
const readable=new Set([".txt",".md",".csv",".tsv",".log",".json",".yaml",".yml",".toml",".py",".js",".mjs",".sh",".html",".css",".xml",".ini",".conf",".sql"]);
const audioFormats=new Map(Object.entries({".webm":"matroska",".ogg":"ogg",".opus":"ogg",".wav":"wav",".m4a":"mov",".mp4":"mov",".mp3":"mp3",".flac":"flac"}));
const safeName=value=>path.basename(String(value||"attachment").replaceAll("\\","/")).replace(/[\p{Cc}\p{Cf}]/gu,"").slice(0,160)||"attachment";
const mediaType=(name,kind)=>kind==="voice"?(types.get(path.extname(name).toLowerCase())||"audio/webm"):
 (types.get(path.extname(name).toLowerCase())||"application/octet-stream");

function run(file,args,input,timeout=25000){
 return new Promise((resolve,reject)=>{
  const child=execFile(file,args,{timeout,maxBuffer:256*1024},(error,stdout)=>{
   if(error)reject(Error(error.killed?"Audio processing timed out":`${path.basename(file)} could not process the audio`));
   else resolve(stdout);
  });
  child.stdin.on("error",()=>{});
  child.stdin.end(input);
 });
}

export function createMedia({data,workspace,ashUrl}){
 const directory=path.join(data,"media");
 const piper=process.env.TRINITY_PIPER||path.join(os.homedir(),"raksha-vocie","piper","piper");
 const model=path.join(os.homedir(),"raksha-vocie","en_US-amy-medium.onnx");
 const voiceModels={ash:process.env.TRINITY_ASH_VOICE_MODEL||model,mystica:process.env.TRINITY_MYSTICA_VOICE_MODEL||model};
 const filePath=id=>path.join(directory,id);

 async function store(name,kind,bytes,extra={}){
  if(!bytes.length||bytes.length>MEDIA_LIMIT)throw Error("Each attachment must be between 1 byte and 8 MiB.");
  const item={id:randomUUID(),name:safeName(name),kind,size:bytes.length,...extra};
  item.type=mediaType(item.name,kind);
  await fs.mkdir(directory,{recursive:true,mode:0o700});
  await fs.writeFile(filePath(item.id),bytes,{mode:0o600,flag:"wx"});
  return item;
 }

 async function transcribe(bytes,format){
  const temp=await fs.mkdtemp(path.join(os.tmpdir(),"trinity-transcribe-"));
  try{
   const source=path.join(temp,"source"),wav=path.join(temp,"voice.wav");
   await fs.writeFile(source,bytes,{mode:0o600});
   await run(process.env.TRINITY_FFMPEG||"ffmpeg",["-nostdin","-v","error","-protocol_whitelist","file,pipe","-f",format,"-i",source,"-map","0:a:0","-ac","1","-ar","16000","-t","120","-c:a","pcm_s16le",wav]);
   const response=await fetch(new URL("/api/transcribe",ashUrl),{
    method:"POST",headers:{"content-type":"audio/wav"},body:await fs.readFile(wav),signal:AbortSignal.timeout(50000),
   });
   if(!response.ok)throw Error("Whisper could not transcribe this audio");
   return String((await response.json()).text||"").trim().slice(0,4000);
  }finally{await fs.rm(temp,{recursive:true,force:true})}
 }

 async function receive(items){
  if(!Array.isArray(items)||items.length>MAX_ATTACHMENTS)throw Error("Attach up to four files per message.");
  let total=0;
  const decoded=items.map(item=>{
   if(typeof item?.base64!=="string"||item.base64.length>Math.ceil(MEDIA_LIMIT/3)*4||!/^[A-Za-z0-9+/]*={0,2}$/.test(item.base64))throw Error("Invalid or oversized attachment.");
   const bytes=Buffer.from(item.base64,"base64");
   if(!bytes.length||bytes.length>MEDIA_LIMIT)throw Error("Each attachment must be between 1 byte and 8 MiB.");
   total+=bytes.length;
   const name=safeName(item.name),kind=item.kind==="voice"?"voice":"file";
   const format=audioFormats.get(path.extname(name).toLowerCase());
   if(kind==="voice"&&!format)throw Error("Unsupported voice-note format.");
   return {bytes,name,kind,format,recorded:kind==="voice"&&item.recorded===true};
  });
  if(total>MESSAGE_MEDIA_LIMIT)throw Error("Attachments are limited to 16 MiB per message.");
  const attachments=[];
  for(const {bytes,name,kind,format,recorded} of decoded){
   const extra=recorded?{recorded:true}:{};
   if(kind==="voice"){
    try{extra.transcript=await transcribe(bytes,format);if(!extra.transcript)extra.transcription="No speech detected."}
    catch{extra.transcription="Transcript unavailable. The original recording is saved."}
   }
   attachments.push(await store(name,kind,bytes,extra));
  }
  return attachments;
 }

 async function attachmentContext(history,{paths=false}={}){
  const items=history.slice(-8).flatMap(message=>(message.attachments||[])
   .filter(item=>!item.generated).map(item=>({...item,role:message.role}))).slice(-8);
  const context=[];
  let remaining=12000;
  for(const item of items){
   if(!/^[0-9a-f-]{36}$/i.test(item.id))continue;
   const filename=filePath(item.id);
   let block=`${item.role} attachment: ${item.name} (${item.size} bytes)`;
   if(paths)block+="\nLocal file: "+filename;
   if(item.transcript)block+="\nVoice transcript: "+item.transcript.slice(0,4000);
   else if(readable.has(path.extname(item.name).toLowerCase())&&remaining>0){
    let handle;
    try{
     handle=await fs.open(filename,"r");
     const sample=Buffer.alloc(Math.min(4000,remaining));
     const {bytesRead}=await handle.read(sample);
     const text=sample.subarray(0,bytesRead).toString("utf8");
     if(!text.includes("\0"))block+="\nFile excerpt: "+text;
     remaining-=bytesRead;
    }catch{}finally{await handle?.close()}
   }
   context.push(block);
  }
  return context.join("\n\n").slice(0,16000);
 }

 async function outgoing(text,role,wantsVoice){
  const attachments=[],failures=[];
  const matches=[...text.matchAll(/^\[attach:([^\r\n\]]+)\][ \t]*$/gm)];
  for(const match of matches.slice(0,MAX_ATTACHMENTS-1)){
   const relative=match[1].trim();
   try{
    if(path.isAbsolute(relative)||relative.split(/[\\/]/).some(part=>part.startsWith(".")))throw Error();
    const root=await fs.realpath(workspace);
    const file=await fs.realpath(path.resolve(root,relative));
    if(!file.startsWith(root+path.sep))throw Error();
    const stat=await fs.stat(file);
    if(!stat.isFile()||stat.size>MEDIA_LIMIT)throw Error();
    attachments.push(await store(path.basename(file),"file",await fs.readFile(file)));
   }catch{failures.push("Couldn’t attach "+safeName(relative)+".")}
  }
  const content=text.replace(/^\[attach:[^\r\n\]]+\][ \t]*$/gm,"").trim();
  if(wantsVoice&&content){
   const temp=await fs.mkdtemp(path.join(os.tmpdir(),"trinity-voice-"));
   try{
    const wav=path.join(temp,"reply.wav");
    const spoken=content.replace(/https?:\/\/\S+/g,"link").replace(/[`*_#>/]/g," ").slice(0,3000);
    await run(piper,["--model",voiceModels[role],"--length_scale",role==="ash"?"1.12":"0.98","--output_file",wav],spoken+"\n");
    attachments.push(await store(`${role}-voice.wav`,"voice",await fs.readFile(wav),{generated:true}));
   }catch{failures.push("Spoken reply unavailable.")}
   finally{await fs.rm(temp,{recursive:true,force:true})}
  }
  return {text:[content,...failures].filter(Boolean).join("\n\n"),attachments};
 }

 async function serve(req,res,item,download){
  const filename=filePath(item.id),{size}=await fs.stat(filename);
  const inline=!download&&/^(image|audio)\//.test(item.type);
  const headers={
   "content-type":inline?item.type:"application/octet-stream",
   "content-disposition":(inline?"inline":"attachment")+"; filename*=UTF-8''"+encodeURIComponent(item.name).replace(/['()*]/g,ch=>"%"+ch.charCodeAt(0).toString(16)),
   "accept-ranges":"bytes","cache-control":"private, no-store","x-content-type-options":"nosniff",
   "content-security-policy":"default-src 'none'; sandbox",
  };
  let start=0,end=size-1,status=200;
  if(req.headers.range){
   const range=req.headers.range.match(/^bytes=(\d*)-(\d*)$/);
   if(range&&(range[1]||range[2])){
    if(range[1]){
     start=Number(range[1]);
     if(range[2])end=Math.min(end,Number(range[2]));
    }else start=Math.max(0,size-Number(range[2]));
   }else start=size;
   if(start>=size||start>end){res.writeHead(416,{"content-range":`bytes */${size}`});res.end();return}
   status=206;headers["content-range"]=`bytes ${start}-${end}/${size}`;
  }
  headers["content-length"]=end-start+1;
  res.writeHead(status,headers);
  if(req.method==="HEAD"){res.end();return}
  createReadStream(filename,{start,end}).on("error",()=>res.destroy()).pipe(res);
 }
 return {receive,attachmentContext,outgoing,serve};
}
