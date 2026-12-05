import assert from "node:assert/strict";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {mkdtemp, readFile, rm, writeFile} from "node:fs/promises";
import {createServer} from "node:http";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {createInterface} from "node:readline";
import {setTimeout} from "node:timers/promises";
import {fileURLToPath} from "node:url";
import test from "node:test";

test("Trinity sends direct requests to Ash and displays the serving model", {timeout: 10000}, async t => {
 const temp=await mkdtemp(join(tmpdir(),"trinity-test-"));
 const calls=[];
 const ash=createServer(async (req,res)=>{
  if(req.url==="/health"){res.end("ok");return}
  let raw="";
  for await(const chunk of req)raw+=chunk;
  calls.push(JSON.parse(raw));
  res.writeHead(200,{"content-type":"text/event-stream"});
  for(const event of [
   {model:"nvidia/nemotron-3-ultra-550b-a55b:free",provider:"OmniRoute"},
   {token:"17 × 19 = 323."},
   {done:true},
  ])res.write("data: "+JSON.stringify(event)+"\n\n");
  res.end("data: [DONE]\n\n");
 });
 ash.listen(0,"127.0.0.1");
 await once(ash,"listening");
 const child=spawn(process.execPath,[fileURLToPath(new URL("../server.mjs",import.meta.url))],{
  env:{
   ...process.env,
   TRINITY_PORT:"0",
   TRINITY_DATA_DIR:join(temp,"data"),
   TRINITY_WORKSPACE:join(temp,"workspace"),
   TRINITY_ASH_URL:"http://127.0.0.1:"+ash.address().port+"/api/chat-stream",
   TRINITY_ASH_REASONING_MODEL:"",
   TRINITY_CODEX_BIN:join(temp,"no-codex"),
  },
  stdio:["ignore","pipe","inherit"],
 });
 t.after(async ()=>{
  if(child.exitCode===null){
   const closed=once(child,"close");
   child.kill();
   await closed;
  }
  ash.closeAllConnections();
  await new Promise(resolve=>ash.close(resolve));
  await rm(temp,{recursive:true,force:true});
 });
 const lines=createInterface({input:child.stdout});
 const [line]=await once(lines,"line");
 const room=line.match(/RAKSHA_TRINITY_READY (http:\/\/\S+)/)?.[1];
 assert.ok(room,line);
 const post=text=>fetch(room+"/api/message",{
  method:"POST",headers:{"content-type":"application/json"},body:JSON.stringify({text}),
 });
 const getState=async ()=>(await fetch(room+"/api/state")).json();
 assert.equal((await (await fetch(room+"/api/health")).json()).ash,true);
 assert.ok((await post("A room note mentioning @Ash.")).ok);
 assert.deepEqual(calls,[]);
 assert.ok((await post("Okay cool @Ash Calculate 17 × 19.")).ok);
 let state;
 for(let attempt=0;attempt<80;attempt++){
  state=await getState();
  if(!state.busy)break;
  await setTimeout(25);
 }
 assert.equal(state.auto,false);
 assert.equal(calls.length,1);
 assert.equal(calls[0].message,"Calculate 17 × 19.");
 assert.equal(calls[0].thinking,"high");
 assert.equal(calls[0].use_omniroute,true);
 assert.equal(calls[0].trinity_mode,"direct");
 assert.equal(calls[0].omniroute_model,"openrouter/nvidia/nemotron-3-ultra-550b-a55b:free");
 assert.match(calls[0].room_context,/room note/);
 assert.equal(state.messages.at(-1).text,"17 × 19 = 323.");
 assert.equal(state.messages.at(-1).model,"OmniRoute · nvidia/nemotron-3-ultra-550b-a55b:free");
 assert.ok((await post("No @Ash try that again.")).ok);
 for(let attempt=0;attempt<80 && calls.length<2;attempt++)await setTimeout(25);
 assert.equal(calls[1].message,"try that again.");
 assert.deepEqual(calls[1].trinity_prior_requests,["Calculate 17 × 19."]);
 const upload=await fetch(room+"/api/message",{
  method:"POST",headers:{"content-type":"application/json"},
  body:JSON.stringify({attachments:[{name:"test.txt",base64:Buffer.from("text attachment").toString("base64")}]}),
 });
 assert.ok(upload.ok);
 const saved=(await getState()).messages.find(message=>message.attachments?.length);
 const attachment=saved.attachments[0];
 const download=await fetch(room+"/api/attachments/"+attachment.id,{headers:{range:"bytes=0-3"}});
 assert.equal(download.status,206);
 assert.equal(await download.text(),"text");
 assert.match(download.headers.get("content-disposition"),/attachment/);
 assert.ok((await(await fetch(room+"/api/export")).json()).some(message=>message.id===saved.id));
});

test("Mystica resumes the room’s saved Codex thread", {timeout: 10000}, async t => {
 const temp=await mkdtemp(join(tmpdir(),"trinity-resume-test-"));
 const fake=join(temp,"codex.mjs");
 const threadId="11111111-2222-4333-8444-555555555555";
 await writeFile(fake,`#!/usr/bin/env node
import {writeFileSync} from "node:fs";
const args=process.argv.slice(2);
if(args[0]==="login"){console.log("Logged in using ChatGPT");process.exit(0)}
const resume=args.indexOf("resume");
if(resume!==-1&&args[resume+1]!==${JSON.stringify(threadId)})process.exit(1);
for await(const ignored of process.stdin){}
console.log(JSON.stringify({type:"thread.started",thread_id:${JSON.stringify(threadId)}}));
writeFileSync(args[args.indexOf("--output-last-message")+1],resume===-1?"First Mystica turn":"Resumed Mystica turn");
`,{mode:0o700});
 const child=spawn(process.execPath,[fileURLToPath(new URL("../server.mjs",import.meta.url))],{
  env:{
   ...process.env,TRINITY_PORT:"0",TRINITY_CODEX_BIN:fake,
   TRINITY_DATA_DIR:join(temp,"data"),TRINITY_WORKSPACE:join(temp,"workspace"),
  },
  stdio:["ignore","pipe","inherit"],
 });
 t.after(async ()=>{
  if(child.exitCode===null){
   const closed=once(child,"close");
   child.kill();
   await closed;
  }
  await rm(temp,{recursive:true,force:true});
 });
 const lines=createInterface({input:child.stdout});
 const [line]=await once(lines,"line");
 const room=line.match(/RAKSHA_TRINITY_READY (http:\/\/\S+)/)?.[1];
 assert.ok(room,line);
 const control=body=>fetch(room+"/api/control",{
  method:"POST",headers:{"content-type":"application/json"},body:JSON.stringify(body),
 });
 async function checkTurn(expected){
  assert.ok((await control({action:"start",first:"mystica",cadence:180})).ok);
  for(let attempt=0;attempt<100;attempt++){
   const state=await(await fetch(room+"/api/state")).json();
   assert.equal(state.error,"");
   if(!state.busy&&state.messages.at(-1)?.text===expected){
    assert.ok((await control({action:"pause"})).ok);
    return;
   }
   await setTimeout(25);
  }
  assert.fail("No Mystica reply: "+expected);
 }
 await checkTurn("First Mystica turn");
 assert.equal(JSON.parse(await readFile(join(temp,"data/mystica-session.json"),"utf8")).threadId,threadId);
 await checkTurn("Resumed Mystica turn");
});
