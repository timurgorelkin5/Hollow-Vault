use godot::prelude::*;
use godot::classes::RefCounted;
mod dungeon04;
mod combat04;
mod ultimate07;
mod enemies04;
mod boss_rush08;
mod rush_bridge09;
mod campaign010;
mod risk110;
mod world110;
mod build110;
mod boss_supply118;
mod hitbox119;
mod room_preview119;
mod magnet123;
mod weapon_swap124;
mod melee126;
mod melee128;
mod weapon129;
mod tutorial1214;
use boss_supply118::BossSupply118;
use build110::Build110;
use boss_rush08::BossRush08;
use rush_bridge09::{ROLL_TIME09,roll_span09};
use combat04::{Crate03,CombatFx03};
use enemies04::{Hazard03,EliteState110,BossTempo110,BossPhrase112,RoomTactics112,AzMusic113,BossFacing113};
const DIR:[(i32,i32);4]=[(0,-1),(1,0),(0,1),(-1,0)];
const MYTHOS_COUNT117:usize=6;
const CENTER:Vector2=Vector2::new(320.,188.);
const HIT_PUSH_TIME103:f32=0.18;
fn miniboss_kind1214(k:i32)->bool{(100..=105).contains(&k)}
fn miniboss_radius1214(k:i32)->f32{[13.,14.,12.5,13.5,14.,13.][(k-100).clamp(0,5)as usize]}
#[derive(Clone,Copy)] struct Room{kind:i32,links:u8,shape:i32,cleared:bool,visited:bool,loot:bool,depth:i32,hidden:bool,offers:[i32;3],offer_rarity:[i32;3],bought:u8}
#[derive(Clone,Copy)] struct Enemy{push114:Vector2,follow_count:u8,follow_time:f32,follow_total:f32,follow_dir:Vector2,p:Vector2,hp:f32,max:f32,k:i32,cool:f32,flash:f32,boss:bool,phase:i32,z:u32,slow:f32,attack:i32,wind:f32,aim:Vector2,anchor:Vector2,motion:f32,serial:u32}
#[derive(Clone,Copy,Default)] struct ShotMotion112{owner:u32,id:i32,kind:u8,turn:f32,accel:f32,split:f32,curve:f32}
#[derive(Clone,Copy)] struct Bullet{p:Vector2,v:Vector2,life:f32,damage:f32,hostile:bool,k:i32,pierce:u8,bounces:u8,crit:bool,last_target:u32,hit_lock:f32,chain:u8,frost:f32,reflected:bool,reflect_art1210:i32,hits:[u32;12],hit_count:u8,variant:u8,motion112:ShotMotion112}
#[derive(Clone,Copy)] struct Drop{p:Vector2,k:i32,magnet123:magnet123::Magnet123,token129:u32,vel129:Vector2}
impl Drop{
    fn new(p:Vector2,k:i32,token129:u32)->Self{Self{p,k,magnet123:magnet123::Magnet123::default(),token129,vel129:Vector2::ZERO}}
}
#[derive(Clone,Copy)] struct PickupEvent129{serial:u32,k:i32,at:Vector2,player:Vector2,age:f32}
const PICKUP_TTL129:f32=0.34;
#[derive(Clone,Copy)] struct EnemyDeath1211{z:u32,k:i32,biome:i32,p:Vector2,aim:Vector2,age:f32}
const ENEMY_DEATH_TTL1211:f32=1.25;
struct Rng(u64);
impl Rng{fn next(&mut self)->u64{self.0^=self.0<<13;self.0^=self.0>>7;self.0^=self.0<<17;self.0}fn range(&mut self,n:usize)->usize{(self.next()%n as u64) as usize}fn unit(&mut self)->f32{self.range(10000) as f32/10000.}}
#[derive(GodotClass)]
#[class(base=RefCounted)]
struct VaultCore{
    tutorial1214:tutorial1214::Tutorial1214,
    boss_supply118:BossSupply118,
    melee_combo128:melee128::Combo128,
    hit_contact129:Option<Vector2>,
    pickup_token129:u32,pickup_events129:Vec<PickupEvent129>,enemy_deaths1211:Vec<EnemyDeath1211>,
    impulse115:Vector2,impulse_left115:f32,impulse_total115:f32,
    walk114:Vector2,volley114:u32,volley_kind114:i32,
    guard114:f32,guard_dir114:Vector2,guard_len114:f32,guard_cone114:f32,guard_id114:i32,guard_reflect1210:bool,guard_paid114:bool,blocks114:u32,
    base:Base<RefCounted>,
    rng:Rng,seed:i64,rooms:[Option<Room>;36],order:[i32;MYTHOS_COUNT117],floor:i32,room:usize,hero:i32,p:Vector2,
    hp:f32,max_hp:f32,armor:f32,energy:f32,coins:i32,weapon:[i32;2],slot:usize,ammo:i32,
    audio1217:Vec<f32>,attack_serial113:i64,fire_cd:f32,dash_cd:f32,dash_time:f32,skill_cd:f32,inv:f32,reload:f32,t:f32,dash_v:Vector2,
    unlocked:bool,wave:i32,waves:i32,dead:bool,win:bool,kill:i32,cleared:i32,
    enemies:Vec<Enemy>,bullets:Vec<Bullet>,drops:Vec<Drop>,relic:u32,last_hit:i32,flash:f32,skill_fx:f32,
    corridor_dir:i32,corridor_to:usize,corridor_progress:f32,corridor_lateral:f32,dungeon_event:i32,
    rarity:[i32;2],mag:[i32;2],combo:i32,combo_time:f32,next_enemy_id:u32,
    crates:Vec<Crate03>,crate_broken:[u64;36],hit_fx:Vec<CombatFx03>,crit_fx:f32,reflect_fx:f32,charge04:f32,
    hazards03:Vec<Hazard03>,trap_clock03:f32,trap_serial03:u32,
    ult_charge07:f32,ult_left07:f32,ult_total07:f32,ult_aim07:Vector2,ult_origin07:Vector2,ult_stage07:u8,ult_serial07:u32,ult_tick07:f32,ult_suppress07:bool,
    rush08:BossRush08,dash_skill09:bool,
    risk110:risk110::RiskProgress110,
    world110:world110::WorldProgress110,
    hit_push_dir103:Vector2,hit_push_left103:f32,hit_push_distance103:f32,hit_serial103:u32,
    boss_tempo110:BossTempo110,boss_phrase112:BossPhrase112,az_music113:AzMusic113,boss_facing113:BossFacing113,elite110:Vec<EliteState110>,reserve110:[i32;2],reserve_cap110:[i32;2],
    room_hit110:bool,flawless_rooms110:i32,flawless_boss_mask110:u32,flawless_last110:i32,flawless_serial110:u32,
    build110:Build110,
    room112:RoomTactics112,
    corridor_preview119:room_preview119::CorridorPreview119,
    ground_weapons124:Vec<weapon_swap124::GroundWeapon124>,ground_token124:u32,
}
#[godot_api]
impl IRefCounted for VaultCore{
 fn init(base:Base<RefCounted>)->Self{Self{base,tutorial1214:tutorial1214::Tutorial1214::default(),boss_supply118:BossSupply118::default(),melee_combo128:melee128::Combo128::default(),hit_contact129:None,pickup_token129:0,pickup_events129:Vec::new(),enemy_deaths1211:Vec::with_capacity(32),impulse115:Vector2::ZERO,impulse_left115:0.,impulse_total115:0.,walk114:Vector2::ZERO,volley114:0,volley_kind114:0,guard114:0.,guard_dir114:Vector2::ZERO,guard_len114:0.,guard_cone114:0.,guard_id114:0,guard_reflect1210:false,guard_paid114:false,blocks114:0,audio1217:Vec::with_capacity(256),attack_serial113:0,rng:Rng(12345),seed:0,rooms:[None;36],order:[4,5,6,7,8,9],floor:0,room:14,hero:0,p:CENTER,hp:6.,max_hp:6.,armor:3.,energy:100.,coins:0,weapon:[16,-1],slot:0,ammo:0,fire_cd:0.,dash_cd:0.,dash_time:0.,skill_cd:0.,inv:0.,reload:0.,t:0.,dash_v:Vector2::ZERO,unlocked:true,wave:0,waves:0,dead:false,win:false,kill:0,cleared:0,enemies:Vec::with_capacity(64),bullets:Vec::with_capacity(768),drops:Vec::with_capacity(64),relic:0,last_hit:0,flash:0.,skill_fx:0.,
    corridor_dir:-1,corridor_to:0,corridor_progress:0.,corridor_lateral:0.,dungeon_event:0,
    rarity:[0,0],mag:[0,0],combo:0,combo_time:0.,next_enemy_id:1,crates:Vec::with_capacity(24),crate_broken:[0;36],
    hit_fx:Vec::with_capacity(64),crit_fx:0.,reflect_fx:0.,charge04:0.,
    hazards03:Vec::with_capacity(128),trap_clock03:0.,trap_serial03:0,
    ult_charge07:0.,ult_left07:0.,ult_total07:0.,ult_aim07:Vector2::RIGHT,ult_origin07:CENTER,ult_stage07:0,ult_serial07:0,ult_tick07:0.,ult_suppress07:false,rush08:BossRush08::default(),dash_skill09:false,risk110:risk110::RiskProgress110::default(),world110:world110::WorldProgress110::default(),hit_push_dir103:Vector2::ZERO,hit_push_left103:0.,hit_push_distance103:0.,hit_serial103:0,
    boss_tempo110:BossTempo110::default(),boss_phrase112:BossPhrase112::default(),az_music113:AzMusic113::default(),boss_facing113:BossFacing113::default(),elite110:Vec::with_capacity(16),reserve110:[-2;2],reserve_cap110:[-2;2],
    room_hit110:false,flawless_rooms110:0,flawless_boss_mask110:0,flawless_last110:0,flawless_serial110:0,build110:Build110::default(),room112:RoomTactics112::default(),corridor_preview119:room_preview119::CorridorPreview119::default(),ground_weapons124:Vec::new(),ground_token124:0}}
}
impl VaultCore{
 // Six actual stages span the same old difficulty curve; final god is not weakened.
 fn difficulty117(&self)->f32{self.floor.clamp(0,(MYTHOS_COUNT117-1)as i32)as f32*9./(MYTHOS_COUNT117-1)as f32}
 fn neighbor(i:usize,d:usize)->Option<usize>{let(x,y)=(i as i32%6,i as i32/6);let (dx,dy)=DIR[d];let (a,b)=(x+dx,y+dy);if (0..6).contains(&a)&&(0..6).contains(&b){Some((b*6+a)as usize)}else{None}}
 fn generate(&mut self){if self.rush08.active(){self.generate_rush09();}else{self.generate03();}}
 fn shape(&self)->i32{self.rooms[self.room].unwrap().shape}
 fn obstacles(shape:i32)->Vec<(f32,f32,f32,f32)>{Self::obstacles03(shape)}
 fn valid(&self,p:Vector2,r:f32)->bool{self.valid03(p,r)}
 fn move_at(&self,p:Vector2,v:Vector2,r:f32)->Vector2{self.move_at03(p,v,r)}
 fn enter(&mut self,r:usize,d:Option<usize>){self.enter03(r,d);}
 fn spawn_wave(&mut self){self.spawn_wave03();self.room_wave_started112();}
 fn bullet(&mut self,p:Vector2,dir:Vector2,speed:f32,damage:f32,hostile:bool,k:i32){
    if self.bullets.len()<1000{self.bullets.push(Bullet{p,v:dir.normalized_or_zero()*speed,life:4.,damage,hostile,k,pierce:0,bounces:0,crit:false,last_target:0,hit_lock:0.,chain:0,frost:0.,reflected:false,reflect_art1210:-1,hits:[0;12],hit_count:0,variant:0,motion112:ShotMotion112::default()});}
 }
 fn hurt(&mut self,damage:f32,k:i32){
  self.hurt_from103(damage,k,Vector2::DOWN);
 }
 // Authoritative hit response. Short ease-out displacement, not a stun or a dash.
 // The existing invulnerability, HP/armor damage and game rules are preserved.
 fn hurt_from103(&mut self,damage:f32,k:i32,away:Vector2){
  if self.inv>0.||self.dash_time>0.||self.dead||self.win||damage<=0.{return;}
  self.room_hit110=true;self.inv=0.85;self.flash=0.22;self.last_hit=k;
  let armored=self.armor>0.;
  if armored{self.armor=(self.armor-damage).max(0.);}else{self.hp-=damage;if self.hp<=0.{self.hp=0.;self.dead=true;self.rush08.died();}}
  self.cancel_melee128(false);self.cancel_impulse115();self.hit_serial103=self.hit_serial103.wrapping_add(1).max(1);
  self.hit_push_dir103=if away.length_squared()>0.0001{away.normalized_or_zero()}else{Vector2::DOWN};
  self.hit_push_distance103=if armored{9.}else{13.};
  self.hit_push_left103=if self.dead{0.}else{HIT_PUSH_TIME103};
 }
 fn cancel_impulse115(&mut self){self.impulse115=Vector2::ZERO;self.impulse_left115=0.;self.impulse_total115=0.;}
 fn start_impulse115(&mut self,dir:Vector2,distance:f32,duration:f32,initial:f32){
    if self.dash_time>0.||self.corridor_dir>=0||self.dead||self.win||self.ultimate_active07(){return;}
    let v=dir.normalized_or_zero()*distance;
    self.p=self.move_at(self.p,v*initial,6.);
    self.impulse115=v*(1.-initial);self.impulse_left115=duration;self.impulse_total115=duration;
 }
 fn move_impulse115(&mut self,d:f32){
    if self.impulse_left115<=0.{return;}
    let before=self.impulse_left115/self.impulse_total115.max(0.001);
    self.impulse_left115=(self.impulse_left115-d).max(0.);
    let after=self.impulse_left115/self.impulse_total115.max(0.001);
    self.p=self.move_at(self.p,self.impulse115*(before*before-after*after).max(0.),6.);
    if self.impulse_left115<=0.{self.cancel_impulse115();}
 }
 fn clear_hit_push103(&mut self){self.hit_push_left103=0.;self.hit_push_dir103=Vector2::ZERO;self.hit_push_distance103=0.;}
 fn move_hit_push103(&mut self,d:f32){
  if self.hit_push_left103<=0.{return;}
  let before=self.hit_push_left103/HIT_PUSH_TIME103;
  self.hit_push_left103=(self.hit_push_left103-d).max(0.);
  let after=self.hit_push_left103/HIT_PUSH_TIME103;
  let delta=self.hit_push_distance103*(before*before-after*after).max(0.);
  self.p=self.move_at(self.p,self.hit_push_dir103*delta,6.);
 }
 fn swing(&mut self,a:Vector2,len:f32,dmg:f32,all:bool){let p=self.p;
  // Route even the legacy unused swing helper through the same authoritative
  // damage path; no alternate direct-HP write can bypass boss resistance.
  let body=self.boss_radius04()-6.;
  let hits:Vec<usize>=self.enemies.iter().enumerate().filter(|(_,e)|{let v=e.p-p;e.hp>0.&&v.length()<len+if e.boss{body}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)-6.}else{0.}&&(all||v.normalized_or_zero().dot(a)>0.18)}).map(|(i,_)|i).collect();
  for i in hits{self.damage_enemy03(i,dmg,false,0.,0,p);}
  self.bullets.retain(|b|!b.hostile||b.p.distance_to(p)>len||(!all&&(b.p-p).normalized_or_zero().dot(a)<0.18));
 }
 fn cancel_melee128(&mut self,clear:bool){
    if clear{self.melee_combo128.clear();}else{self.melee_combo128.reset();}
    self.guard114=0.;self.cancel_impulse115();
    self.hit_fx.retain(|fx|!(100..=138).contains(&fx.k));
 }
 fn reset_run09(&mut self,seed:i64,hero:i32){self.audio1217.clear();
    self.pickup_events129.clear();self.enemy_deaths1211.clear();self.cancel_melee128(true);
    self.clear_corridor_preview119();self.ground_weapons124.clear();self.ground_token124=0;
    self.seed=seed;self.rng=Rng(seed as u64|1);self.hero=hero.clamp(0,4);self.floor=0;
    if self.rush08.active(){self.order=self.rush08.order();}else{self.order=campaign010::campaign_order010(seed);}
    self.max_hp=if self.hero==3{8.}else{6.};self.hp=self.max_hp;self.armor=3.;self.energy=100.;self.coins=0;
    self.weapon=[[16,-1],[2,-1],[5,-1],[3,-1],[4,-1]][self.hero as usize];self.rarity=[0,0];self.slot=0;self.ammo=0;
    self.relic=0;self.dead=false;self.win=false;self.kill=0;self.cleared=0;self.t=0.;
    self.fire_cd=0.;self.dash_cd=0.;self.skill_cd=0.;self.dash_time=0.;self.dash_skill09=false;self.inv=0.;self.reload=0.;self.flash=0.;self.skill_fx=0.;self.last_hit=0;
    self.corridor_dir=-1;self.corridor_progress=0.;self.corridor_lateral=0.;self.dungeon_event=0;
    self.hazards03.clear();self.trap_clock03=0.;self.trap_serial03=0;
    self.boss_supply118=BossSupply118::default();self.guard114=0.;self.walk114=Vector2::ZERO;self.cancel_impulse115();self.clear_hit_push103();self.hit_serial103=0;self.build110.reset();
    self.reset_combat03();self.reset_ultimate07();self.risk_reset110();self.world_reset110();
    self.generate();
 }
}
#[godot_api]
impl VaultCore{
 #[func]fn new_run(&mut self,seed:i64,hero:i32){self.tutorial1214=tutorial1214::Tutorial1214::default();self.rush08=BossRush08::default();self.reset_run09(seed,hero);}
 #[func]fn new_boss_rush(&mut self,seed:i64,hero:i32){self.tutorial1214=tutorial1214::Tutorial1214::default();self.rush08=BossRush08::start_with_unlocks(seed,None,self.build110.unlocks);self.reset_run09(seed,hero);}
 #[func]fn new_boss_rush_after_death(&mut self,seed:i64,hero:i32,previous_biome:i32){self.tutorial1214=tutorial1214::Tutorial1214::default();let plan=self.rush08.restart_with_unlocks(seed,previous_biome,self.build110.unlocks);self.rush08=plan;self.reset_run09(seed,hero);}
 #[func]fn new_tutorial1214(&mut self,hero:i32){self.tutorial_new_impl1214(hero);}
 #[func]fn tutorial_data1214(&self)->PackedInt32Array{self.tutorial_data_impl1214()}
 #[func]fn tutorial_retry1214(&mut self)->bool{self.tutorial_retry_impl1214()}
 #[func]fn tutorial_advance1214(&mut self)->bool{self.tutorial_advance_impl1214()}
 #[func]fn tutorial_note_map1214(&mut self){self.tutorial_map1214();}
 #[func]fn set_meta_unlocks110(&mut self,mask:i64){self.build110.unlocks=(mask.max(0) as u32)&4095;}
 #[func]fn meta_unlocks110(&self)->i64{self.build110.unlocks as i64}
 // Compatibility for older clients only: no inventory, action or side effects.
 #[func]fn use_blank110(&mut self)->bool{false}
 #[func]fn blank_data110(&self)->PackedFloat32Array{PackedFloat32Array::from(&[0.0_f32;7][..])}
 #[func]fn synergy_data110(&self)->PackedFloat32Array{self.synergy_packet110()}
 // Presentation-only data: existing invulnerable/guard and real enemy timers.
 // Header [invulnerability, guard, guard_dir_x, guard_dir_y]; live actor stride8
 // [array_index, native_id, x, y, poison_seconds, slow_seconds, thermal_fx_remaining, boss].
 #[func]fn status_visual1212(&self)->PackedFloat32Array{
    if self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
    let mut v=vec![if self.dash_time<=0.{self.inv.max(0.)}else{0.},self.guard114.max(0.),self.guard_dir114.x,self.guard_dir114.y];
    for (i,e) in self.enemies.iter().enumerate(){
       if e.hp<=0.{continue;}
       let poison=self.build110.poison.iter().find(|p|p.z==e.z).map_or(0.,|p|p.remaining);
       let heat=self.hit_fx.iter().filter(|f|f.k==260&&f.amount==e.z as f32&&f.life>0.).map(|f|f.life/f.max.max(0.001)).fold(0.,f32::max);
       if poison>0.||e.slow>0.||heat>0.{v.extend([i as f32,e.z as f32,e.p.x,e.p.y,poison,e.slow,heat,e.boss as i32 as f32]);}
    }
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn weapon_stats110(&self,id:i32,rank:i32)->PackedFloat32Array{self.weapon_stats_packet110(id,rank)}
 #[func]fn weapon_rarity_floor129(&self,id:i32)->i32{crate::weapon129::rarity_floor129(id)}
 #[func]fn weapon_charge_duration129(&self,id:i32,rank:i32)->f32{self.charge_duration129_impl(id,rank)}
 #[func]fn melee_combo128(&self)->PackedFloat32Array{
    if let Some(a)=self.melee_combo128.active(){PackedFloat32Array::from(&[a.serial as f32,a.weapon as f32,a.stage as f32,a.duration,a.aim[0],a.aim[1],a.origin[0],a.origin[1],a.elapsed][..])}else{PackedFloat32Array::new()}
 }
 #[func]fn reset_melee_combo128(&mut self){self.cancel_melee128(false);}
 #[func]fn shot_visuals110(&self)->PackedInt32Array{let mut v=vec![];for b in &self.bullets{// The negative render-only marker preserves the incoming hostile artwork.
     let art=if b.reflected&&b.reflect_art1210>=0{-1-b.reflect_art1210}else if b.hostile&&(100..=105).contains(&b.reflect_art1210){b.reflect_art1210}else{b.variant as i32};v.extend([b.k,art]);}PackedInt32Array::from(v.as_slice())}
 #[func]fn run_mode(&self)->i32{self.rush08.mode()}
 #[func]fn boss_rush_data(&self)->PackedInt32Array{PackedInt32Array::from(&self.rush08.data()[..])}
 #[func]fn boss_rush_chest_data(&self)->PackedFloat32Array{self.rush_chest_data09()}
 #[func]fn choose_rush_weapon(&mut self,chest:i32)->bool{self.choose_rush_weapon09(chest)}
 #[func]fn switch_weapon(&mut self,slot:i32){let before=self.slot;self.switch_weapon03(slot);self.tutorial_swap1214(before);}
 #[func]fn interact(&mut self,choice:i32){if !self.tutorial_interact_portal1214(choice){self.interact03(choice);self.tutorial_interact_done1214();}}
 #[func]fn teleport(&mut self,room:i32){self.teleport03(room);}
 #[func]fn step(&mut self,dt:f64,mv:Vector2,aim:Vector2,fire:bool,dash:bool,skill:bool,reload:bool){
    if self.dead||self.win{self.cancel_melee128(true);self.cancel_ultimate07();self.prune_phrase112();self.prune_music113();return;}
    let tutorial_before1214=self.tutorial_before1214();
    let d=(dt as f32).clamp(0.,0.035);self.t+=d;self.build110.tick(d);self.melee_combo128.tick(d);for e in self.pickup_events129.iter_mut(){e.age+=d;}self.pickup_events129.retain(|e|e.age<PICKUP_TTL129);for e in self.enemy_deaths1211.iter_mut(){e.age+=d;}self.enemy_deaths1211.retain(|e|e.age<ENEMY_DEATH_TTL1211);
    for x in [&mut self.fire_cd,&mut self.dash_cd,&mut self.skill_cd,&mut self.inv,&mut self.flash,&mut self.skill_fx]{*x=(*x-d).max(0.);}
    let dir=if aim.length()>0.01{aim.normalized()}else{Vector2::RIGHT};let mv=mv.normalized_or_zero();
    if self.corridor_dir>=0{self.cancel_melee128(true);self.cancel_impulse115();self.clear_hit_push103();self.cancel_ultimate07();self.transition03(mv,d);return;}
    if dash&&self.dash_cd<=0.{self.cancel_melee128(false);self.cancel_impulse115();self.guard114=0.;self.clear_hit_push103();self.dash_time=ROLL_TIME09;self.dash_skill09=false;self.dash_cd=if self.relic&2!=0{0.85/1.5}else{1.25/1.5};self.dash_v=if mv.length()>0.{mv}else{dir};}
    let roll_before=self.dash_time;
    let roll_remaining=(roll_before-d).max(0.);
    // Ren's existing skill dash retains its original movement/activation. Only
    // the regular dedicated roll uses the slower integrated easing curve.
    let step=if roll_before>0.&&!self.dash_skill09{self.dash_v*roll_span09(roll_before,roll_remaining)}
        else if roll_remaining>0.{self.dash_v*(430.*d)}else{mv*(116.*d*self.slime_walk102())};
    let prior114=self.p;self.p=self.move_at(self.p,step,6.);
    let vel=if roll_before>0. {Vector2::ZERO}else{(self.p-prior114)/d.max(0.001)};
    self.walk114+=(vel-self.walk114)*(d*9.).min(1.);
    if roll_before>0.||self.ultimate_active07(){self.cancel_impulse115();self.clear_hit_push103();}else{self.move_impulse115(d);self.move_hit_push103(d);}
    self.dash_time=roll_remaining;
    if roll_before>0.&&roll_remaining<=0.{if !self.dash_skill09{self.inv=self.inv.max(d);self.roll_end110();}self.dash_skill09=false;}
    if self.unlocked{if self.transition03(mv,d){self.cancel_melee128(true);self.cancel_impulse115();self.cancel_ultimate07();return;}self.armor=(self.armor+d*0.6).min(3.);}
    if reload{self.start_reload03();}
    self.player_attack03(dir,fire,skill,d);
    self.ultimate_tick07(d,dir);self.tutorial_tick1214();
    self.enemy_update03(d);self.tick_phrase112(d);self.tick_music113(d);
    self.risk_tick110();
    self.trap_update03(d);
    self.projectiles03(d);self.poison_tick110(d);self.prune_music113();self.tick_boss_supply118(d);
    self.capture_mimic_death1210();
    // Snapshot dead ordinary actors before retain/loot. Stable identity and
    // exact native death position survive simultaneous removals/wave creation.
    let biome=self.order[self.floor as usize];
    let mc=self.mimic_corpse1210_impl();let mimic_id=if mc.len()>=6{mc[0] as u32}else{0};
    for e in self.enemies.iter().filter(|e|e.hp<=0.&&!e.boss&&e.z!=mimic_id){
        if biome==9&&self.rooms[self.room].is_some_and(|r|r.kind==4)&&matches!(e.phase,7|8){continue;}
        if (4..=9).contains(&biome)&&((0..=2).contains(&e.k)||miniboss_kind1214(e.k)){self.enemy_deaths1211.push(EnemyDeath1211{z:e.z,k:e.k,biome,p:e.p,aim:e.aim,age:0.});}
    }
    let mut defeated=vec![];self.enemies.retain(|e|{if e.hp<=0.{defeated.push((e.p,e.k));false}else{true}});
    for (p,k) in defeated{self.defeated03(p);if miniboss_kind1214(k){self.miniboss_reward1214(p);self.tutorial_miniboss_dead1214(k);}}
    self.prune_phrase112();self.collect_drops03(d,prior114);self.track_boss_facing113(d);
    if !self.unlocked&&self.enemies.is_empty(){
        if self.wave<self.waves{if self.room_next_wave_ready112(d){self.wave+=1;self.spawn_wave();}}
        else{self.unlocked=true;self.rooms[self.room].as_mut().unwrap().cleared=true;self.coins+=2;self.energy=(self.energy+8.).min(100.);self.flawless_clear110();self.risk_cleared110();self.world_cleared110();self.rush_cleared09();}
    }
    self.tutorial_after1214(tutorial_before1214);
 }
 #[func]fn combat_intentions114(&self)->PackedFloat32Array{self.intentions114()}
 // Events are recorded only after the simulation accepts a shot, hit or guard.
 #[func]fn drain_audio1217(&mut self)->PackedFloat32Array{
    let packet=PackedFloat32Array::from(self.audio1217.as_slice());
    self.audio1217.clear();packet
 }
 #[func]fn audio_actors1217(&self)->PackedFloat32Array{
    let mut v=Vec::with_capacity(self.enemies.len()*10);
    for e in &self.enemies{
      v.extend([e.z as f32,e.k as f32,e.p.x,e.p.y,e.boss as i32 as f32,e.phase as f32,e.wind,e.attack as f32,e.serial as f32,e.cool]);
    }
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn attack_serial113(&self)->i64{self.attack_serial113}
 #[func]fn state(&self)->PackedFloat32Array{let r=self.rooms[self.room].unwrap();PackedFloat32Array::from(&[self.p.x,self.p.y,self.hp,self.max_hp,self.armor,self.energy,self.coins as f32,self.floor as f32,self.order[self.floor as usize]as f32,self.room as f32,r.kind as f32,r.shape as f32,r.links as f32,self.rush_public_unlocked09() as i32 as f32,self.weapon[0]as f32,self.weapon[1]as f32,self.slot as f32,self.dash_cd,self.skill_cd,self.inv,self.dead as i32 as f32,self.win as i32 as f32,self.kill as f32,self.cleared as f32,self.hero as f32,r.loot as i32 as f32,self.wave as f32,self.waves as f32,self.flash,self.skill_fx,self.ammo as f32,self.reload,self.relic as f32,self.last_hit as f32,self.dash_time,MYTHOS_COUNT117 as f32,self.hit_push_dir103.x,self.hit_push_dir103.y,self.hit_push_left103,self.hit_serial103 as f32][..])}
 #[func]fn map_data(&self)->PackedInt32Array{let mut v=vec![];for(i,r)in self.rooms.iter().enumerate(){if let Some(r)=r{if r.hidden{continue;}v.extend([i as i32,r.kind,r.links as i32,r.cleared as i32,r.visited as i32]);}}PackedInt32Array::from(v.as_slice())}
 #[func]fn actors(&self)->PackedFloat32Array{let mut v=vec![];for e in &self.enemies{v.extend([e.p.x,e.p.y,e.k as f32,e.hp,e.max,e.boss as i32 as f32,e.flash,e.cool]);}PackedFloat32Array::from(v.as_slice())}
 // [stable_id, kind, biome, death_x, death_y, last_aim_x, last_aim_y, age].
 #[func]fn enemy_death_data1211(&self)->PackedFloat32Array{
    if self.corridor_dir>=0{return PackedFloat32Array::new();}
    let mut v=vec![];for e in &self.enemy_deaths1211{v.extend([e.z as f32,e.k as f32,e.biome as f32,e.p.x,e.p.y,e.aim.x,e.aim.y,e.age]);}PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn miniboss_data1214(&self)->PackedFloat32Array{self.miniboss_data1214_impl()}
 #[func]fn miniboss_room1214(&self)->i32{self.miniboss_room1214_impl().map_or(-1,|i|i as i32)}
 #[func]fn enemy_identity112(&self)->PackedInt32Array{let v:Vec<i32>=self.enemies.iter().map(|e|e.z as i32).collect();PackedInt32Array::from(v.as_slice())}
 // Read-only actual enemy attack presentation. Exactly the actor packet order
 // and eight fields per stable identity; never advances or mutates simulation.
 #[func]fn enemy_pose1212(&self)->PackedFloat32Array{
    let mut v=Vec::with_capacity(self.enemies.len()*8);
    for e in &self.enemies{v.extend([e.z as f32,e.wind,e.attack as f32,e.motion,e.cool,e.slow,e.aim.x,e.aim.y]);}
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn az_music_data113(&self)->PackedFloat32Array{self.az_music_data113_impl()}
 #[func]fn az_music_hazard_data113(&self)->PackedFloat32Array{self.az_music_hazard_data113_impl()}
 #[func]fn az_ensemble_data113(&self)->PackedFloat32Array{self.az_ensemble_data113_impl()}
 #[func]fn boss_supply_data118(&self)->PackedFloat32Array{let a=self.boss_supply118;PackedFloat32Array::from(&[a.z as f32,a.elapsed,a.mana.count_ones()as f32,a.hearts.count_ones()as f32,a.heal_wait][..])}
 #[func]fn boss_action_data118(&self)->PackedFloat32Array{
    if let Some((i,e))=self.enemies.iter().enumerate().find(|(_,e)|e.boss&&e.hp>0.){
        return PackedFloat32Array::from(&[i as f32,e.z as f32,e.attack as f32,e.wind,e.phase as f32,(e.serial&0x7fffff)as f32,e.cool,e.motion,e.follow_count as f32,e.follow_time][..]);
    }
    PackedFloat32Array::new()
 }
 #[func]fn boss_facing_data113(&self)->PackedFloat32Array{self.boss_facing_data113_impl()}
 #[func]fn boss_size_data112(&self)->PackedFloat32Array{self.boss_size_data112_impl()}
 #[func]fn boss_phrase_data112(&self)->PackedFloat32Array{self.boss_phrase_data112_impl()}
 #[func]fn boss_shot_data112(&self)->PackedFloat32Array{self.boss_shot_data112_impl()}
 #[func]fn boss_dps_data110(&self)->PackedFloat32Array{self.boss_dps_data110_impl()}
 #[func]fn boss_tempo_data110(&self)->PackedInt32Array{self.boss_tempo_data110_impl()}
 #[func]fn elite_data(&self)->PackedFloat32Array{self.elite_data110_impl()}
 #[func]fn ammo_data(&self)->PackedInt32Array{self.ammo_data110_impl()}
 #[func]fn flawless_data(&self)->PackedInt32Array{self.flawless_data110_impl()}
 #[func]fn shot_data(&self)->PackedFloat32Array{let mut v=vec![];for b in &self.bullets{v.extend([b.p.x,b.p.y,b.v.x,b.v.y,b.hostile as i32 as f32,b.k as f32]);}PackedFloat32Array::from(v.as_slice())}
 #[func]fn pickup_visual_data129(&self)->PackedFloat32Array{
    if self.corridor_dir>=0{return PackedFloat32Array::new();}
    let mut v=Vec::with_capacity(self.drops.len()*6);
    for a in &self.drops{v.extend([a.p.x,a.p.y,a.k as f32,a.token129 as f32,a.vel129.x,a.vel129.y]);}
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn pickup_event_data129(&self)->PackedFloat32Array{
    if self.corridor_dir>=0{return PackedFloat32Array::new();}
    let mut v=Vec::with_capacity(self.pickup_events129.len()*8);
    for e in &self.pickup_events129{v.extend([e.serial as f32,e.k as f32,e.at.x,e.at.y,e.player.x,e.player.y,e.age,PICKUP_TTL129]);}
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn drop_data(&self)->PackedFloat32Array{let mut v=vec![];for a in &self.drops{v.extend([a.p.x,a.p.y,a.k as f32]);}PackedFloat32Array::from(v.as_slice())}
 #[func]fn obstacles_data(&self)->PackedFloat32Array{let mut v=vec![];for(x,y,w,h)in Self::obstacles(self.shape()){v.extend([x,y,w,h]);}PackedFloat32Array::from(v.as_slice())}
 #[func]fn seed_number(&self)->i64{self.seed}
 #[func]fn run_order_data(&self)->PackedInt32Array{self.run_order_data04()}
 #[func]fn campaign_order_for_seed(&self,seed:i64)->PackedInt32Array{PackedInt32Array::from(&campaign010::campaign_order010(seed)[..])}
 #[func]fn corridor_data(&self)->PackedFloat32Array{self.corridor_data03()}
 #[func]fn corridor_room_preview119(&self,which:i32)->godot::builtin::VarDictionary{self.corridor_preview_packet119(which)}
 #[func]fn loot_data(&self)->PackedInt32Array{self.loot_data03()}
 #[func]fn ground_weapon_data124(&self)->PackedFloat32Array{self.ground_weapon_data124_impl()}
 #[func]fn pick_ground_weapon124(&mut self,token:i32)->bool{let accepted=self.pick_ground_weapon124_impl(token);self.tutorial_pick_weapon1214(accepted);accepted}
 #[func]fn campaign_chest_data(&self)->PackedFloat32Array{self.campaign_chest_data09()}
 #[func]fn campaign_shop_data(&self)->PackedFloat32Array{self.campaign_shop_data09()}
 #[func]fn campaign_reward_data(&self)->PackedFloat32Array{self.campaign_reward_data09()}
 #[func]fn secret_data(&self)->PackedInt32Array{self.secret_data03()}
 #[func]fn risk_room_data(&self)->PackedFloat32Array{self.risk_room_data110()}
 #[func]fn risk_room_map_data(&self)->PackedInt32Array{self.risk_room_map_data110()}
 #[func]fn champion_data(&self)->PackedFloat32Array{self.champion_data110()}
 #[func]fn room_event_data(&self)->PackedInt32Array{self.room_event_data110()}
 #[func]fn room_tactics_data112(&self)->PackedFloat32Array{self.room_tactics_data112_impl()}
 #[func]fn room_actor_tactics112(&self)->PackedFloat32Array{self.room_actor_tactics112_impl()}
 #[func]fn world_resource_data(&self)->PackedInt32Array{self.world_data110()}
 #[func]fn chest_lock_data(&self)->PackedFloat32Array{self.chest_lock_data110()}
 #[func]fn mimic_data(&self)->PackedFloat32Array{self.mimic_data110()}
 #[func]fn mimic_visual126(&self)->PackedFloat32Array{self.mimic_visual126_impl()}
 #[func]fn mimic_corpse1210(&self)->PackedFloat32Array{self.mimic_corpse1210_impl()}
 #[func]fn mimic_set_visual_heading1210(&mut self,id:i64,dir:i32){self.mimic_heading1210_impl(id,dir);}
 #[func]fn world_room_data(&self)->PackedFloat32Array{self.world_room_data110()}
 #[func]fn cover_flip_data(&self)->PackedFloat32Array{self.cover_flip_data110()}
 #[func]fn secret_floor_data(&self)->PackedFloat32Array{self.secret_floor_data110()}
 #[func]fn generation_data(&self)->PackedInt32Array{self.generation_data03()}
 #[func]fn hazards_data(&self)->PackedFloat32Array{self.hazards_data03()}
 #[func]fn actor_hurtboxes119(&self)->PackedFloat32Array{
    let mut v=vec![];let biome=self.order[self.floor as usize];
    for (i,e) in self.enemies.iter().enumerate(){if e.hp<=0.{continue;}let (zones,n)=hitbox119::zones(biome,e.k,e.boss,e.phase);for z in &zones[..n]{v.extend([i as f32,e.p.x+z[0],e.p.y+z[1],z[2],z[3]]);}}
    PackedFloat32Array::from(v.as_slice())
 }
 #[func]fn combat_data(&self)->PackedFloat32Array{self.combat_data03_impl()}
 #[func]fn activate_ultimate(&mut self,aim:Vector2)->bool{let accepted=self.activate_ultimate07(aim);self.tutorial_ultimate1214(accepted);accepted}
 #[func]fn ultimate_data(&self)->PackedFloat32Array{self.ultimate_data07()}
 #[func]fn crate_data(&self)->PackedFloat32Array{self.crate_data03_impl()}
 #[func]fn combat_fx_data(&self)->PackedFloat32Array{self.combat_fx_data03_impl()}
 #[func]fn combat_data03(&self)->PackedFloat32Array{self.combat_data03_impl()}
 #[func]fn crate_data03(&self)->PackedFloat32Array{self.crate_data03_impl()}
 #[func]fn combat_fx_data03(&self)->PackedFloat32Array{self.combat_fx_data03_impl()}

}
struct VaultLibrary;
#[gdextension]
unsafe impl ExtensionLibrary for VaultLibrary{}
