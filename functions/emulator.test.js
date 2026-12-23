// Run only against the local demo project. Every run creates isolated fixtures.
const test = require("node:test");
const assert = require("node:assert/strict");
const { randomUUID } = require("node:crypto");
const { initializeApp, deleteApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");
const project = "demo-padelhub";
process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";
const app = initializeApp({projectId:project});
const db = getFirestore();
const run = randomUUID().replaceAll("-","");
const endpoint = "http://127.0.0.1:5001/" + project + "/us-central1/";
const rest = "http://127.0.0.1:8080/v1/projects/" + project + "/databases/(default)/documents/";

async function identity(role) {
  const email = role + run + "@example.test", password = "practice-pass-2026";
  const user = await getAuth().createUser({email,password});
  if(role==="owner") await getAuth().setCustomUserClaims(user.uid,{owner:true});
  const response = await fetch("http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=demo",{method:"POST",body:JSON.stringify({email,password,returnSecureToken:true}),headers:{"Content-Type":"application/json"}});
  return (await response.json()).idToken;
}
async function call(name,token,data) {
  const response = await fetch(endpoint+name,{method:"POST",headers:{"Authorization":"Bearer "+token,"Content-Type":"application/json"},body:JSON.stringify({data})});
  return {status:response.status,body:await response.json()};
}
async function write(path,token,fields) {
  return fetch(rest+path,{method:"PATCH",headers:{"Authorization":"Bearer "+token,"Content-Type":"application/json"},body:JSON.stringify({fields})});
}
test("role boundaries, concurrent checkout, retry, pickup and return", async t=>{
  t.after(()=>deleteApp(app));
  const player = await identity("player"), owner = await identity("owner");
  const cat="categories/"+run;
  const fields={name:{stringValue:"Rackets"}};
  assert.equal((await write(cat,player,fields)).status,403);
  assert.equal((await write(cat,owner,fields)).status,200);
  const product="equipment/"+run;
  const gear={name:{stringValue:"Club carbon"},category:{stringValue:run},price:{integerValue:"12000"},available:{integerValue:"1"},out:{integerValue:"0"},image:{stringValue:"racket"}};
  assert.equal((await write(product,owner,gear)).status,200);
  assert.equal((await write(product,player,gear)).status,403);
  const unavailable = {id:run+"missing",quantity:1,price:12000};
  const order={key:run,days:2,items:[{id:run,quantity:1,price:12000}]};
  const partial = await call("reserve",player,{...order,items:[order.items[0],unavailable]});
  assert.equal(partial.body.error.status,"FAILED_PRECONDITION");
  assert.equal((await db.doc(product).get()).get("available"),1);
  const other={...order,key:randomUUID().replaceAll("-","")};
  const results=await Promise.all([call("reserve",player,order),call("reserve",player,other)]);
  assert.equal(results.filter(r=>r.status===200).length,1,JSON.stringify(results));
  assert.equal(results.filter(r=>r.body.error?.status==="FAILED_PRECONDITION").length,1);
  const winner=results[0].status===200?0:1;
  const id=results[winner].body.result.id;
  assert.equal((await call("reserve",player,winner===0?order:other)).body.result.id,id);
  assert.equal((await db.doc(product).get()).get("available"),0);
  assert.equal((await db.doc("rentals/"+id).get()).get("total"),24000);
  const secondPlayer = await identity("visitor");
  const rentalPath = rest+"rentals/"+id;
  const readAs = token => fetch(rentalPath,{headers:{Authorization:"Bearer "+token}});
  assert.equal((await readAs(player)).status,200);
  assert.equal((await readAs(secondPlayer)).status,403);
  assert.equal((await fetch(rest+product,{method:"DELETE",headers:{Authorization:"Bearer "+owner}})).status,403);
  assert.equal((await call("processRental",player,{id,status:"Collected"})).status,403);
  for(const status of ["Collected","Returned","Returned"]){
    assert.equal((await call("processRental",owner,{id,status})).status,200);
  }
  const stock=(await db.doc(product).get()).data();
  assert.equal(stock.available,1);assert.equal(stock.out,0);
  assert.equal((await fetch(rest+product,{method:"DELETE",headers:{Authorization:"Bearer "+owner}})).status,200);
  assert.equal((await db.collection("events").where("rental","==",id).get()).size,2);
});
