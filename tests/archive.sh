#!/bin/bash
# Test the iOS archive writer against the WebCrypto reader on the macOS runner.
set -euo pipefail
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp ios/Drive.swift "$dir/test.swift"
cat >> "$dir/test.swift" <<'SWIFT'
let sample = try sealArchive("Jurnal uji ☀",password:"uji-arsip-1234")
print(String(decoding:sample,as:UTF8.self))
SWIFT
xcrun swift -D ARCHIVE_TEST "$dir/test.swift" >"$dir/sample.json"
node - "$dir/sample.json" <<'JS'
const assert = require("node:assert/strict")
const crypto = require("node:crypto")
const {subtle} = crypto.webcrypto
const {format,salt,iv,ciphertext,checksum}=require(process.argv[2])
assert.equal(format,"Sakoo/v1/PBKDF2-SHA256/600000/AES-256-GCM")
assert.equal(crypto.createHash("sha256").update(JSON.stringify({format,salt,iv,ciphertext})).digest("hex"),checksum)
const bytes=s=>Buffer.from(s,"base64")
async function read(pass,data){
 const material=await subtle.importKey("raw",Buffer.from(pass),"PBKDF2",false,["deriveKey"])
 const key=await subtle.deriveKey({name:"PBKDF2",hash:"SHA-256",iterations:600000,salt:bytes(salt)},material,{name:"AES-GCM",length:256},false,["decrypt"])
 return Buffer.from(await subtle.decrypt({name:"AES-GCM",iv:bytes(iv),additionalData:Buffer.from(format)},key,data)).toString()
}
async function test(){
 const data=bytes(ciphertext)
 assert.equal(await read("uji-arsip-1234",data),"Jurnal uji ☀")
 await assert.rejects(read("wrong-password",data))
 data[0]^=1
 await assert.rejects(read("uji-arsip-1234",data))
}
test().catch(e=>{console.error(e);process.exitCode=1})
JS
