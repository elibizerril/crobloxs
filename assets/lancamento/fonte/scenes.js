const PI=Math.PI;
export function iconA(k){
 k.cam.position.set(-3,8.5,33);k.cam.lookAt(1.3,6.3,0);
 k.put('dragao',-1.6,-2.2,3,2.1,PI+.06,.05);
 k.kid(8.6,17.4,'#ff4d4d','#ffcf9e','#5a3218',.34);k.rope([7.7,3.1,15.5],[.2,4.6,8.6],.5);return{}}
export function iconB(k){
 k.cam.position.set(4,6.5,36);k.cam.lookAt(-1.1,7.8,0);
 k.put('colosso',1.2,-3.6,0,1.5,PI+.05,0);
 k.kid(-9.2,18,'#2f8cff','#ffcf9e','#5a3218',.34);k.rope([-8.3,3.1,16.1],[-.6,4,6],.5);return{}}
export function cover1(k){
 k.cam.position.set(13,11.5,42);k.cam.lookAt(.6,7,0);
 k.put('dragao',1,-1.6,3,2.15,PI+.22,.05);
 k.kid(8.6,18.4,'#ff4d4d','#ffcf9e','#5a3218',.32);k.kid(12.4,16.4,'#2f8cff','#c98a5a','#20160f',.28);k.kid(-3.4,20.2,'#ffc22e','#f3c39a','#b5541c',.3);
 k.rope([7.7,3.1,16.5],[2.2,5,8.8],.5);k.rope([11.2,3.1,14.7],[2.8,4.4,8.2],.5);k.rope([-3.1,3.1,18.1],[.9,4.4,8.9],.5);
 k.put('sapo',-11.5,0,15.5,1.15,PI-.1,0,true);k.put('slime',-17,0,7,1.15,PI-.1);k.put('cogumelo',19.5,0,9,1.1,PI+.35);
 return{text:[['PUXE O MONSTRO<br>DO BURACO!','--s:22px;font-size:112px;left:44px;top:86px;transform:rotate(-3deg);transform-origin:left top']]}}
export function cover2(k){
 k.cam.position.set(0,12,46);k.cam.lookAt(0,6.6,0);
 k.put('colosso',0,-3,-3,1.5,PI);
 k.put('caranguejo',-19.5,0,14,1,PI-.4);k.put('polvo',-13,0,17.5,1,PI-.28);k.put('sapo',-7,0,20.5,1.2,PI-.12);k.put('slime',-1.2,0,22,1.2,PI);k.put('sapo',4.6,0,21,1.2,PI+.1,0,true);k.put('galinha',9.8,0,19,1.05,PI+.2);k.put('yeti',15.8,0,15.5,.95,PI+.32);k.put('cacto',21.5,0,12,.95,PI+.42);
 return{text:[['15 MONSTROS PARA PUXAR!','--s:22px;font-size:128px;left:0;top:34px;width:1920px']]}}
const bg=(k,c)=>{while(k.S.children.length)k.S.remove(k.S.children[0]);k.S.background=new k.T.Color(c);k.S.fog=null;k.S.add(new k.T.HemisphereLight('#ffffff','#b8a8d8',2.2));const l=new k.T.DirectionalLight('#fff',2.4);l.position.set(6,14,16);l.castShadow=true;k.S.add(l);k.cam.position.set(0,5,22);k.cam.lookAt(0,3.6,0)};
const cyl=k=>new k.T.CylinderGeometry(.5,.5,1,48).rotateZ(PI/2);
export function icon_forca(k){bg(k,'#ff5d5d');const g=new k.T.Group();g.position.set(0,3.6,0);g.rotation.set(.25,-.35,.38);k.S.add(g);const c=cyl(k);
 k.add(c,'#e9edf5',[0,0,0],[8,.9,.9],[0,0,0],0,g);for(const s of[-1,1]){k.add(c,'#ffc62e',[s*2.7,0,0],[1.1,5,5],[0,0,0],0,g);k.add(c,'#3a2a5c',[s*3.8,0,0],[.9,3.8,3.8],[0,0,0],0,g)}
 return{text:[['x2','--s:26px;font-size:330px;left:0;width:1024px;top:640px']]}}
export function icon_cercado(k){bg(k,'#5cc85a');
 k.put('sapo',-2.5,1.6,-1,.95,PI-.2);k.put('slime',2.4,1.6,-1,.95,PI+.2);k.put('galinha',0,3.2,-4,.95,PI);
 for(let i=-2;i<=2;i++)k.add(k.box,'#8e5c36',[i*1.9,1.9,2],[.7,3.2,.5]);for(const y of[1.2,2.5])k.add(k.box,'#b87a48',[0,y,2.3],[9,.6,.35]);
 return{text:[['+6','--s:24px;font-size:270px;left:0;width:1024px;top:735px']]}}
export function icon_puxao(k){bg(k,'#8b5cf6');
 k.put('golem',0,1.2,-3,.78,PI);for(const [x,c] of[[-3,'#ff4d4d'],[0,'#ffc22e'],[3,'#2f8cff']]){const g=k.kid(x,4,c,'#ffcf9e','#5a3218',.3);g.rotation.y=0;g.position.y=-1.3;k.rope([x,1.9,1.8],[x*.3,4.3,-1.4],.2)}
 return{text:[['x2','--s:26px;font-size:250px;left:0;width:1024px;top:700px']]}}
