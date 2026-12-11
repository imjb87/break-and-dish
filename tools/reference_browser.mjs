import { chromium } from "playwright";
import fs from "node:fs/promises";
const output="/tmp/reference-browser";
const browser=await chromium.launch({channel:"chrome",headless:true,args:["--no-sandbox","--enable-webgl","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
const page=await browser.newPage({viewport:{width:1656,height:720},deviceScaleFactor:1});
const errors=[];
page.on("pageerror",error=>errors.push(String(error)));
try{
  await page.goto("https://8ballpool.com/en/game",{waitUntil:"domcontentloaded",timeout:40000});
  await page.waitForTimeout(15000);
  await page.screenshot({path:output+"/entry.png"});
  const consent=page.getByRole("button",{name:/reject all|decline all|necessary only/i}).first();
  if(await consent.isVisible()) await consent.click({timeout:3000});
  // Enter only a publicly offered guest experience. Never log in, bypass access
  // restrictions or join a multiplayer match.
  const guest=page.getByRole("button",{name:/^play as guest$|^continue as guest$/i}).first();
  if(await guest.isVisible()){
    await guest.click({timeout:5000});
    await page.waitForTimeout(15000);
  }
  await page.screenshot({path:output+"/guest.png"});
  const practice=page.getByRole("button",{name:/^practice offline$|^practice arena$|^offline practice$/i}).first();
  if(await practice.isVisible()){
    await practice.click({timeout:5000});
    await page.waitForTimeout(10000);
    await page.screenshot({path:output+"/practice.png"});
  }
  const text=await page.locator("body").innerText({timeout:5000}).catch(()=> "");
  const frames=page.frames().map(f=>f.url());
  const canvases=await page.locator("canvas").count();
  const report={url:page.url(),title:await page.title(),text:text.slice(0,12000),frames,canvases,errors};
  console.log(JSON.stringify(report,null,2));
  await fs.writeFile(output+"/report.json",JSON.stringify(report,null,2));
}catch(error){
  console.log(String(error));
  await fs.writeFile(output+"/error.txt",String(error));
  await page.screenshot({path:output+"/error.png"}).catch(()=>{});
}finally{await browser.close();}
