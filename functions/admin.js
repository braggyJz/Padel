const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");
async function main() {
  const projectId = process.env.GCLOUD_PROJECT;
  if (!projectId) throw Error("Set GCLOUD_PROJECT to your Firebase project ID.");
  initializeApp({ projectId });
  const [command, uid] = process.argv.slice(2);
  if (command === "owner" && uid) {
    const auth = getAuth();
    const user = await auth.getUser(uid);
    await auth.setCustomUserClaims(uid, { ...user.customClaims, owner: true });
    console.log("Owner claim granted. Sign out and sign back in.");
    return;
  }
  if (command !== "seed") throw Error("Use seed or owner <Firebase Auth UID>.");
  const db = getFirestore();
  const products = [
    ["PH1001","Carbon Control","Rackets",12000,8,"racket"],
    ["PH1002","Match Ball Trio","Balls",2500,20,"balls"],
    ["PH1003","Court Sprint · EU 42","Shoes",8500,4,"shoes"],
    ["PH1004","Tour Carryall","Bags",4500,6,"bag"],
  ];
  for (const [id,name,category,price,available,image] of products) {
    const cat = db.collection("categories").doc(category.toLowerCase());
    const product = db.collection("equipment").doc(id);
    await db.runTransaction(async tx => {
      const [c,p] = await tx.getAll(cat, product);
      if (!c.exists) tx.create(cat,{ name: category });
      if (!p.exists) tx.create(product,{name,category:cat.id,price,available,out:0,image});
    });
  }
  console.log("Demo catalog ready.");
}
main().catch(error => { console.error(error.message); process.exitCode = 1; });
