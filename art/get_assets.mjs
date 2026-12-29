// Fetches CC0 assets from Poly Haven, checked by md5. node ph.mjs plan|get
import fs from 'fs'; import path from 'path'; import crypto from 'crypto'
const H={headers:{'User-Agent':'asset-fetch/1.0'}}, OUT='D:/ThunderR/scene1/ph'
const tex=['asphalt_02','brown_mud_leaves_01','forest_ground_04','sparse_grass','gravel_road','red_brick_03','cracked_concrete_wall','concrete_wall_008','rusty_corrugated_iron','rusty_metal_02','weathered_planks','white_plaster_02','rock_face_03','sand_01','roof_slates_03','bark_brown_02','wood_floor','rocky_terrain_02','plastered_wall_04']
const mod=['fir_sapling_medium','grass_medium_01','grass_medium_02','concrete_road_barrier','Barrel_01','metal_jerrycan_green','modular_chainlink_fence','ammo_box','dead_tree_trunk','dry_branches_medium_01']
const jobs=[]; const J=async u=>(await fetch(u,H)).json()
for(const t of tex){const j=await J('https://api.polyhaven.com/files/'+t); for(const [k,n] of [['Diffuse','diff'],['nor_gl','nor'],['arm','arm']]){const f=j[k]?.['2k']?.jpg; if(f) jobs.push([t,`tex/${t}_${n}.jpg`,f]); else console.log('missing',t,k)}}
for(const m of mod){const j=await J('https://api.polyhaven.com/files/'+m); const g=j.gltf?.['1k']?.gltf; if(!g){console.log('no gltf',m,Object.keys(j));continue}
 jobs.push([m,`${m}/${m}.gltf`,g]); for(const [p,f] of Object.entries(g.include)) { if(p.includes('..')) throw p; jobs.push([m,`${m}/${p}`,f]) }}
const by={}; let tot=0; for(const [n,,f] of jobs){by[n]=(by[n]||0)+f.size; tot+=f.size}
console.log(Object.entries(by).map(([k,v])=>k+' '+(v/1e6).toFixed(1)).join(', '),'| total',(tot/1e6).toFixed(0),'MB')
if(process.argv[2]=='get'){ if(tot>4e8) throw 'too big'; let i=0,bad=0; await Promise.all(Array.from({length:8},async()=>{while(i<jobs.length){const [,p,f]=jobs[i++]; const o=path.join(OUT,p); if(fs.existsSync(o)&&fs.statSync(o).size==f.size)continue; const b=Buffer.from(await (await fetch(f.url,H)).arrayBuffer()); if(crypto.createHash('md5').update(b).digest('hex')!=f.md5){bad++;console.log('BAD',p);continue} fs.mkdirSync(path.dirname(o),{recursive:true}); fs.writeFileSync(o,b)}})); console.log('done, bad:',bad)}
