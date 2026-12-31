use super::*;

// All warnings and damaging areas are native simulation data, not visual
// timers. Render snapshots never affect combat. Kinds retain a stable
// 0..64 schema; shape 0=disk, 1=capsule, 2=ring, 3=sector.
#[derive(Clone,Copy)]
pub(super) struct Hazard03 {
    kind:i32, shape:i32, p:Vector2, q:Vector2, radius:f32, width:f32,
    warning:f32, warning_total:f32, active:f32, active_total:f32,
    damage:f32, owner:u32, fresh:bool, hit_cd:f32,
    velocity:Vector2, expand:f32, orbit:Vector2, orbit_r:f32, omega:f32,
    angle:f32, spawn_k:i32,
    // Optional native motion/continuation fields for kinds 45..64 only.
    seek102:f32,turn102:f32,grow102:f32,reach102:f32,orbit_grow102:f32,chord102:f32,
    bounce102:bool,trail102:bool,end102:i32,emit102:i32,pulse102:f32,timer102:f32,emit_dir102:Vector2,
}
impl Hazard03 {
    fn new(kind:i32,shape:i32,p:Vector2,q:Vector2,radius:f32,width:f32,warn:f32,active:f32,damage:f32,owner:u32)->Self{
        Self{kind,shape,p,q,radius,width,warning:warn,warning_total:warn,active,active_total:active,damage,owner,
            fresh:true,hit_cd:0.,velocity:Vector2::ZERO,expand:0.,orbit:p,orbit_r:0.,omega:0.,angle:0.,spawn_k:-1,
            seek102:0.,turn102:0.,grow102:0.,reach102:0.,orbit_grow102:0.,chord102:0.,
            bounce102:false,trail102:false,end102:0,emit102:0,pulse102:0.,timer102:0.,emit_dir102:Vector2::RIGHT}
    }
    fn contains(&self,p:Vector2)->bool{
        let d=p-self.p;
        match self.shape {
            0=>d.length()<=self.radius+5.5,
            1=>{let v=self.q-self.p;let l=v.dot(v);let f=if l<0.0001{0.}else{(d.dot(v)/l).clamp(0.,1.)};
                (p-(self.p+v*f)).length()<=self.radius+5.5},
            2=>{
                let ring=(d.length()-self.radius).abs()<=self.width+5.5;
                if ring&&matches!(self.kind,DRUM_RING113|DRUM_DOUBLE113)&&d.length()>0.01&&self.emit_dir102.length()>0.1{
                    d.normalized_or_zero().dot(self.emit_dir102)<=self.chord102.cos()
                }else{ring}
            },
            _=>{let dist=d.length();dist<=self.radius+5.5&&(dist<5.||d.normalized_or_zero().dot((self.q-self.p).normalized_or_zero())>=self.width.cos())},
        }
    }
}
const TAU03:f32=std::f32::consts::TAU;
const MOB_PACE09:f32=1.20;
// Faster arena traversal only; no change to windup, attack lunge or projectile clocks.
const BOSS_LOCOMOTION115:f32=1.45;
const MOB_HP09:f32=1.25;
const MOB_DMG09:f32=1.20;
const ELITE_HP103:f32=1.32;
// Nonboss phase was always zero. It now stores a distinct room-veteran
// trait, never a boss phase: summoned boss minions always retain phase=0.
fn elite103(e:&Enemy)->bool{!e.boss&&e.phase>0}
fn mob_damage103(e:&Enemy)->f32{if elite103(e){MOB_DMG09*1.10}else{MOB_DMG09}}
fn mob_move_pace103(e:&Enemy)->f32{if elite103(e){MOB_PACE09*1.07}else{MOB_PACE09}}
fn mob_shot_pace103(e:&Enemy)->f32{if elite103(e){MOB_PACE09*1.05}else{MOB_PACE09}}
fn mob_recovery_pace103(e:&Enemy)->f32{if elite103(e){MOB_PACE09*1.12}else{MOB_PACE09}}
// 0.10.1: relative to 0.10, HP x1.3, outgoing damage x1.35,
 // recovery pace x1.2, with actual aim/telegraphs and phase-II safe windows intact.
// Displayed boss HP uses a readable run-stage curve, not a hidden multiplication.
const BOSS_DMG09:f32=2.025;
const BOSS_PACE09:f32=1.50;
const BOSS_PROJECTILE_PACE101:f32=1.15;
const BOSS_PHASE2_PACE10:f32=1.14;
const BODY_SCALE10:f32=2./3.;
fn unit03(a:f32)->Vector2{Vector2::new(a.cos(),a.sin())}
fn perp03(v:Vector2)->Vector2{Vector2::new(-v.y,v.x)}

fn arena_end04(p:Vector2,d:Vector2)->Vector2{
    let dx=if d.x>0.0001{(598.-p.x)/d.x}else if d.x< -0.0001{(42.-p.x)/d.x}else{900.};
    let dy=if d.y>0.0001{(314.-p.y)/d.y}else if d.y< -0.0001{(68.-p.y)/d.y}else{900.};
    p+d*dx.min(dy).max(0.).min(700.)
}
impl VaultCore {
    pub(super) fn supply_danger118(&self,p:Vector2)->bool{self.hazards03.iter().any(|h|h.damage>0.&&h.warning<=0.&&h.active>0.15&&h.contains(p))}
    fn biome03(&self)->i32{self.order[self.floor as usize]}
    // Renderer-measured maximum visible alpha half-extents across every 0.10
    // frame and both phases. Fixed actor center, plus 2px room margin. The
    // physical central collision target is smaller than decorative limbs.
    fn boss_center09(&self,p:Vector2)->Vector2 {
        let (w,h)=HALF112[self.biome03().clamp(0,9) as usize];
        Vector2::new(p.x.clamp(32.+w,608.-w),p.y.clamp(42.+h,329.-h))
    }
    fn boss_move_radius09(&self)->f32{(if matches!(self.biome03(),4|6|8|9){36.}else{22.})*BODY_SCALE10}
    fn boss_contact09(&self)->f32{(if matches!(self.biome03(),4|6|8|9){45.}else{34.})*BODY_SCALE10}
    fn level03(&self)->f32{let f=self.difficulty117();if f<=3.{f}else{3.+(f-3.)*0.45}}
    fn time_factor03(&self)->f32{1./(1.+self.level03()*0.065)}
    pub(super) fn make_enemy03(&mut self,p:Vector2,k:i32,boss:bool,minion:bool)->Enemy{
        self.next_enemy_id=self.next_enemy_id.wrapping_add(1).max(1);
        let floor=self.level03();let biome=self.biome03();
        let base=match (biome,k){(0,0)=>4.0,(0,1)=>3.2,(0,2)=>3.4,(1,0)=>4.1,(1,1)=>3.3,(1,2)=>5.1,(2,0)=>5.2,(2,1)=>3.8,(2,2)=>4.1,(3,0)=>3.8,(3,1)=>3.3,(3,2)=>4.5,(4,0)=>4.3,(4,1)=>3.6,(4,2)=>4.2,(5,0)=>4.0,(5,1)=>3.7,(5,2)=>4.7,(6,0)=>3.8,(6,1)=>4.5,(6,2)=>4.0,(7,0)=>5.0,(7,1)=>4.1,(7,2)=>4.4,(8,0)=>5.4,(8,1)=>3.7,(8,2)=>4.1,(9,0)=>4.1,(9,1)=>4.3,_=>4.7};
        // Reduce regular room enemies by 30%; preserve boss and boss-minion HP.
        let hp=if boss{560.+self.difficulty117()*90.+if biome==9&&self.floor+1==MYTHOS_COUNT117 as i32{100.}else{0.}}
            else if minion{(base+floor*0.8)*0.82*MOB_HP09}
            else{(13.6+(base-3.2)*1.6+floor*2.15)*0.70};
        Enemy{push114:Vector2::ZERO,follow_count:0,follow_time:0.,follow_total:0.,follow_dir:Vector2::ZERO,p,hp,max:hp,k,cool:(0.72+self.rng.unit()*0.60)/if boss{BOSS_PACE09}else{MOB_PACE09},flash:0.,boss,phase:0,z:self.next_enemy_id,slow:0.,
            attack:-1,wind:0.,aim:Vector2::RIGHT,anchor:p,motion:0.,serial:0}
    }
    pub(super) fn free_spawn03(&self,p:Vector2,r:f32,player_gap:f32)->bool{
        self.valid(p,r)&&p.distance_to(self.p)>=player_gap&&self.enemies.iter().all(|e|e.hp<=0.||e.p.distance_to(p)>if e.boss{r+(if matches!(self.biome03(),4|6|8|9){46.}else{36.})*BODY_SCALE10}else if miniboss_kind1214(e.k){r+miniboss_radius1214(e.k)+5.}else{r+14.})
    }
    pub(super) fn choose_spawn03(&mut self,r:f32,gap:f32)->Option<Vector2>{
        for _ in 0..144{
            let p=Vector2::new(61.+self.rng.unit()*518.,81.+self.rng.unit()*221.);
            if self.free_spawn03(p,r,gap){return Some(p);}
        }
        // Never introduce an enemy inside an obstacle, even in one of the
        // narrow procedurally arranged rooms. Deterministic fallback scan.
        for j in 0..9{for i in 0..19{
            let p=Vector2::new(65.+i as f32*28.,84.+j as f32*25.);
            if self.free_spawn03(p,r,gap.min(68.)){return Some(p);}
        }}
        None
    }
    pub(super) fn spawn_wave03(&mut self){
        if self.world_spawn_wave110(){return;}
        if self.risk_spawn_wave110(){return;}
        let boss=self.rooms[self.room].unwrap().kind==4;
        if boss{
            let anchors=[Vector2::new(320.,111.),Vector2::new(320.,258.),CENTER,Vector2::new(100.,185.),Vector2::new(540.,185.)];
            let mut selected=None;let mut best=-1.;let radius=self.boss_move_radius09();
            for p0 in anchors {let p=self.boss_center09(p0);let d=p.distance_to(self.p);if self.valid(p,radius)&&d>best{selected=Some(p);best=d;}}
            // Every ordinary and mythos arena has a clear central lane. Keep
            // even fallback anchors inside the same real art/body bounds.
            let p=selected.unwrap_or_else(||self.boss_center09(CENTER));
            let e=self.make_enemy03(p,0,true,false);self.enemies.push(e);
        }else{
            let room=self.rooms[self.room].unwrap();
            // Keep the original single RNG draw for the formation stream;
            // compose count from the generated room's stable depth instead.
            let _=self.rng.range(3);
            // Stable room/wave-specific formation.
            let mut salt=(self.seed as u64).wrapping_mul(0x9e3779b97f4a7c15)^(self.room as u64).wrapping_mul(0xd1b54a32d192ed03)
                ^(self.floor as u64).wrapping_mul(0x94d049bb133111eb)^(self.wave as u64).wrapping_mul(0xbf58476d1ce4e5b9);
            salt^=salt>>31;salt=salt.wrapping_mul(0xbf58476d1ce4e5b9);salt^=salt>>27;
            let sig=salt as usize;
            let mini=self.try_miniboss_spawn1214();
            let n=if mini{self.ordinary_mobs1210(room).saturating_sub(2).max(2)}else{self.ordinary_mobs1210(room)};
            let rotate=self.rng.range(3);
            let mix=match sig%4{
                0=>[0,1,2,0,1,2,0,1],1=>[0,1,2,0,1,0,2,0],
                2=>[0,1,2,2,1,2,0,2],_=>[0,1,2,1,0,1,2,1],
            };
            // More veteran enemies emerge deeper into the run, but never
            // every enemy at once. All three native roles remain present.
            let veterans=if mini||!self.specialist_room110(){0}else if self.floor==0{
                if room.depth>=2&&(sig%3==0||self.wave>=2){1}else{0}
            }else if self.floor<4{
                if room.depth>=2||self.wave>=2{1}else{0}
            }else{1+if self.difficulty117()>=6.&&room.depth>=6&&self.wave>=2&&sig%2==0{1}else{0}};
            let first=sig%n;let second=(first+n/2)%n;let roles=self.role_pair110(sig);
            for i in 0..n{
                let k=((mix[i%mix.len()]+rotate)%3)as i32;
                if let Some(p)=self.room_spawn112(k,i,n,92.){
                    let mut e=self.make_enemy03(p,k,false,false);
                    // Deliberately stagger the initial beat so the heavier
                    // wave cannot synchronously execute its first attack.
                    e.cool+=((i+sig%4)%4)as f32*0.10;
                    if (veterans>0&&i==first)||(veterans>1&&i==second){
                        e.hp*=ELITE_HP103;e.max=e.hp;e.cool+=0.18;self.register_specialist110(&mut e,if i==first{roles.0}else{roles.1});
                    }
                    self.enemies.push(e);
                }
            }
        }
        self.trap_clock03=self.trap_clock03.min(2.1);
    }
    #[allow(dead_code)]
    pub(super) fn enemy_ranks103(&self)->PackedInt32Array {
        PackedInt32Array::from(self.enemies.iter().map(|e|if elite103(e){1}else{0}).collect::<Vec<i32>>().as_slice())
    }
    pub(super) fn setup_traps03(&mut self){
        self.boss_tempo110=BossTempo110::default();self.reset_phrase112();self.reset_music113();self.hazards03.clear();
        self.trap_serial03=0;self.trap_clock03=1.9+self.rng.unit()*0.65;
    }
    fn put_hazard03(&mut self,mut h:Hazard03){
        // Exactly one source multiplier: owner0 environment traps unchanged.
        // No repeated multiplier when the hazard persists across ticks.
        if h.owner!=0 {if let Some(e)=self.enemies.iter().find(|e|e.z==h.owner){h.damage*=if e.boss{BOSS_DMG09}else{mob_damage103(e)};}}
        if self.hazards03.len()<135{self.hazards03.push(h);}
    }
    pub(super) fn disk03(&mut self,kind:i32,p:Vector2,r:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,0,p,p,r,0.,warn,active,dmg,owner));
    }
    fn line03(&mut self,kind:i32,p:Vector2,q:Vector2,r:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,1,p,q,r,0.,warn,active,dmg,owner));
    }
    fn sector03(&mut self,kind:i32,p:Vector2,dir:Vector2,reach:f32,half:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,3,p,p+dir*reach,reach,half,warn,active,dmg,owner));
    }
    pub(super) fn ring03(&mut self,kind:i32,p:Vector2,r:f32,width:f32,expand:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        let mut h=Hazard03::new(kind,2,p,p,r,width,warn,active,dmg,owner);h.expand=expand;self.put_hazard03(h);
    }
    fn move_line03(&mut self,kind:i32,p:Vector2,q:Vector2,r:f32,vel:Vector2,warn:f32,active:f32,dmg:f32,owner:u32){
        let mut h=Hazard03::new(kind,1,p,q,r,0.,warn,active,dmg,owner);h.velocity=vel;self.put_hazard03(h);
    }
    fn orbit_hazard03(&mut self,center:Vector2,r:f32,a:f32,omega:f32,warn:f32,owner:u32){
        let p=center+unit03(a)*r;let mut h=Hazard03::new(13,0,p,p,10.,0.,warn,2.4,1.,owner);
        h.orbit=center;h.orbit_r=r;h.angle=a;h.omega=omega;self.put_hazard03(h);
    }
    fn cap_end03(&self,a:Vector2,dir:Vector2,len:f32,r:f32)->Vector2{
        let n=(len/4.).ceil().max(1.) as usize;
        let mut q=a;
        for i in 1..=n{
            let p=a+dir*(len*i as f32/n as f32);if !self.valid(p,r){break;}q=p;
        }
        q
    }
    fn summon_markers03(&mut self,e:Enemy,warn:f32,k:i32,n:usize){
        let alive=self.enemies.iter().filter(|x|!x.boss&&x.hp>0.).count();
        let pending=self.hazards03.iter().filter(|h|h.spawn_k>=0&&(h.warning>0.||h.end102==4&&h.active>0.)).count();
        let n=n.min(5usize.saturating_sub(alive+pending));
        let base=(e.z as f32*0.137+self.t*0.31)%TAU03;
        for i in 0..n {
            let mut chosen=None;
            for k0 in 0..14{
                let a=base+(i as f32*2.39+k0 as f32*0.46);
                let p=e.p+unit03(a)*(50.+k0 as f32*2.8);
                if self.free_spawn03(p,9.,56.)&&self.hazards03.iter().all(|h|h.spawn_k<0||h.p.distance_to(p)>25.){chosen=Some(p);break;}
            }
            if chosen.is_none(){chosen=self.choose_spawn03(9.,66.);}
            if let Some(p)=chosen{
                let mut h=Hazard03::new(16,0,p,p,13.,0.,warn,0.27,0.,e.z);
                h.spawn_k=(k+i as i32%2).clamp(0,2);self.put_hazard03(h);
            }
        }
    }
    fn emit03(&mut self,e:Enemy,a:Vector2,speed:f32,damage:f32,variant:i32){
        let d=a.normalized_or_zero();
        if d.length()<0.1{return;}
        // Muzzle placement follows the enlarged central body, but is constrained
        // to the actual clear segment so it cannot appear beyond pillars.
        let at=if e.boss{self.cap_end03(e.p,d,(self.boss_radius04()*0.66).clamp(18.,45.),2.)}else{e.p+d*9.};
        self.bullet(at,d,speed*if e.boss{BOSS_PROJECTILE_PACE101}else{mob_shot_pace103(&e)},damage*if e.boss{BOSS_DMG09}else{mob_damage103(&e)},true,self.biome03()*4+variant.clamp(0,3));
    }
    fn fan03(&mut self,e:Enemy,dir:Vector2,n:i32,step:f32,speed:f32,damage:f32,variant:i32){
        if self.room_split_fan112(e,dir,n,step,speed,damage,variant){return;}
        // Preserve the original spacing and every original aim ray. Phase II
        // selected 4/5-shot fans gain one outer flank (+25%/+20%); alternate
        // the extended edge so both sides are not closed at once.
        for j in 0..n{self.emit03(e,dir.rotated((j as f32-(n-1)as f32*0.5)*step),speed,damage,variant);}
        if e.boss&&e.phase>0&&(n==4||n==5){
            let side=if e.serial&1==0{1.}else{-1.};
            self.emit03(e,dir.rotated(side*(n+1)as f32*0.5*step),speed,damage,variant);
        }
    }
    fn volley03(&mut self,e:Enemy,n:i32,speed:f32,damage:f32,variant:i32,angle:f32,gap:bool){
        if e.boss&&e.phase>0&&gap&&n>=10{
            // Add 20-25% shots only to the occupied arc. Its first and last
            // rays are unchanged, retaining the original three-step escape
            // wedge in absolute radians. No extra hazard zones or reduced
            // windup; all projectiles use real collision.
            let occupied=n-2;
            let extra=((occupied as f32)*0.22).round() as i32;
            let count=occupied+extra;
            let step=TAU03/n as f32;
            for j in 0..count{
                let a=angle+step*(2.+(n-3)as f32*j as f32/(count-1)as f32);
                self.emit03(e,unit03(a),speed,damage,variant);
            }
            return;
        }
        for j in 0..n {
            if gap&&(j==0||j==1){continue;}
            let a=angle+j as f32*TAU03/n as f32;self.emit03(e,unit03(a),speed,damage,variant);
        }
    }
    fn enemy_ready03(&self,e:Enemy,d:f32)->bool{self.elite_ready110(e,d)||self.native_enemy_ready110(e,d)}
    fn native_enemy_ready110(&self,e:Enemy,d:f32)->bool{
        if e.boss{return true;}if self.biome03()>=4{return self.ready04(e,d);}
        match (self.biome03(),e.k){
            (0,0)=>d<49.,(0,1)=>d<115.,(0,2)=>d<255.,
            (1,0)=>d<88.,(1,1)=>d<270.,(1,2)=>d<142.,
            (2,0)=>d<59.,(2,1)=>d<129.,(2,2)=>d<270.,
            (3,0)=>d<252.,(3,1)=>d<132.,_=>d<275.,
        }
    }
    fn desired_enemy03(&self,e:Enemy,d:f32,dir:Vector2)->(Vector2,f32){if let Some(v)=self.elite_steering110(e,d,dir){return v;}if self.biome03()>=4{return self.desired04(e,d,dir);}
        let f=self.level03();
        let side=perp03(dir)*(if (e.z&1)==0{1.}else{-1.});
        let lateral=(self.t*1.65+e.z as f32*0.618).sin();
        let away=|near:f32,far:f32|if d<near{-1.}else if d>far{1.}else{0.};
        if e.boss{
            let late=e.phase as f32;
            return match self.biome03(){
                0=>(dir*away(58.,120.)+side*0.43,27.+f*4.+late*8.),
                1=>((CENTER+Vector2::new(40.*(self.t*0.54).sin(),27.*(self.t*0.43).cos())-e.p).normalized_or_zero()+side*0.24,20.+f*3.+late*6.),
                2=>(dir*away(46.,105.)+side*0.16,24.+f*3.+late*11.),
                _=>(dir*away(98.,148.)+side*0.79,35.+f*4.+late*11.),
            }
        }
        match (self.biome03(),e.k){
            (0,0)=>(dir*away(12.,37.)+side*0.24,34.+5.*f),                       // bone warrior
            (0,1)=>(dir*away(38.,80.)+side*0.78,56.+5.5*f),                    // phasing flank, then real leap
            (0,2)=>(dir*away(103.,155.)+side*0.46,28.+4.0*f),                   // ranged bone caster
            (1,0)=>(dir*away(13.,52.)+side*0.19,27.+4.0*f),                    // root crawler
            (1,1)=>(dir*away(80.,128.)+side*(0.83+0.16*lateral),43.+5.*f),     // spore moth circles
            (1,2)=>(dir*away(48.,108.)+side*0.14,19.+3.4*f),                   // immobile puff burst
            (2,0)=>(dir*away(10.,46.)+side*0.1,23.+3.8*f),                     // iron hammer sentinel
            (2,1)=>(dir*away(40.,95.)+side*0.53,47.+5.2*f),                    // furnace runner
            (2,2)=>(dir*away(130.,185.)+side*0.11,16.+3.3*f),                  // slag caster
            (3,0)=>(dir*away(72.,122.)+side*0.93,42.+4.8*f),                   // orbiting eye
            (3,1)=>(dir*away(50.,102.)+side*(0.68+0.21*lateral),60.+5.3*f),    // shard runner
            _=>(dir*away(95.,175.)+side*0.20,25.+3.5*f),                       // beam orb
        }
    }
    fn steer03(&self,p:Vector2,v:Vector2,r:f32,z:u32)->Vector2{
        if v.length()<0.0001{return p;}
        let direct=self.move_at(p,v,r);
        if direct.distance_to(p)>=v.length()*0.42{return direct;}
        let sign=if z&1==0{1.}else{-1.};
        let mut best=direct;let mut score=direct.distance_to(p)*0.4;
        for a in [sign*0.64,-sign*0.64,sign*1.25,-sign*1.25,sign*1.75]{
            let q=self.move_at(p,v.rotated(a),r);let d=q-p;
            let s=d.length()*0.42+d.dot(v.normalized_or_zero())*0.36;
            if s>score{best=q;score=s;}
        }
        best
    }
    fn prepare_enemy03(&mut self,e:&mut Enemy){if self.prepare_elite110(e){return;}if self.biome03()>=4{self.prepare04(e);return;}
        let biome=self.biome03();let floor=self.level03();let rate=self.time_factor03();let p=self.p;let to=p-e.p;
        let dir=if to.length()>0.25{to.normalized_or_zero()}else{unit03(self.t+e.z as f32)};
        e.aim=dir;e.anchor=p;
        let s=e.serial;e.serial=e.serial.wrapping_add(1);
        let owner=e.z;
        if !e.boss {
            let code=biome*3+e.k;
            e.attack=code;
            let warn=match code{0=>0.56,1=>0.62,2=>0.51,3=>0.73,4=>0.78,5=>0.84,6=>0.7,7=>0.67,8=>0.77,9=>0.52,10=>0.63,_=>0.83}*rate/MOB_PACE09;
            e.wind=warn;
            match code{
                0=>self.sector03(4,e.p,dir,40.,0.69,warn,0.21,1.,owner),
                1=>{let q=self.cap_end03(e.p,dir,82.,6.);self.line03(15,e.p,q,8.,warn,0.28,1.,owner);e.anchor=q;},
                2=>self.sector03(17,e.p,dir,112.,0.22,warn,0.16,0.,owner),
                3=>{let q=self.cap_end03(e.p,dir,74.,3.);self.line03(7,e.p,q,8.,warn,0.45,1.,owner);},
                4=>{self.disk03(1,p,20.+floor*1.2,warn,1.35,1.,owner);},
                5=>self.ring03(8,e.p,12.,7.,83.,warn,0.87,1.,owner),
                6=>self.sector03(9,e.p,dir,52.,0.61,warn,0.22,1.2,owner),
                7=>{let q=self.cap_end03(e.p,dir,96.,6.);self.line03(11,e.p,q,8.5,warn,0.38,1.,owner);e.anchor=q;},
                8=>{let q=p+perp03(dir)*(if s&1==0{22.}else{-22.});self.disk03(2,p,19.,warn,0.44,1.,owner);if self.valid(q,6.){self.disk03(2,q,15.,warn+0.16,0.40,1.,owner);}},
                9=>self.sector03(17,e.p,dir,125.,0.38,warn,0.17,0.,owner),
                10=>{let q=self.cap_end03(e.p,dir,102.,6.);self.line03(15,e.p,q,7.,warn,0.28,1.,owner);e.anchor=q;self.disk03(3,q,14.,warn+0.19,0.68,1.,owner);},
                _=>{if s&1==0{let q=self.cap_end03(e.p,dir,205.,2.);self.line03(12,e.p,q,5.5,warn,0.32,1.,owner);}else{self.sector03(17,e.p,dir,105.,0.46,warn,0.14,0.,owner);}},
            }
            return;
        }
        let phase=e.phase;
        let code=self.choose_boss_pattern110(*e,s,dir);
        if matches!(code,ENSEMBLE_I113|ENSEMBLE_II113){self.prepare_ensemble113(e,code,dir);return;}if code>=FIRST_PHRASE112{self.prepare_phrase112(e,code,dir);return;}if code>=NEW_FIRST102{self.prepare_boss102(e,NEW_KIND102+code-NEW_FIRST102,dir,p);return;}
        e.attack=code;
        let warn=(match code{
            100=>0.85,101=>0.72,102=>0.95,104=>0.90,105=>0.83,
            200=>0.88,201=>0.91,202=>0.96,203=>0.89,204=>1.0,205=>0.77,
            300=>0.91,301=>0.87,302=>0.91,303=>0.97,304=>1.02,305=>0.71,306=>0.84,
            400=>0.73,401=>0.96,402=>0.91,403=>0.96,404=>1.0,405=>0.89,_=>0.82,
        })*if phase==0{rate}else{rate*0.94};
        let warn=warn.max(0.62);
        e.wind=warn;
        match code{
            100=>self.sector03(4,e.p,dir,104.,1.02,warn,0.22,1.35,owner),
            101=>self.sector03(17,e.p,dir,150.,0.57,warn,0.18,0.,owner),
            102=>self.summon_markers03(*e,warn,0,if phase==0{2}else{3}),
            104=>{
                let q=p+perp03(dir)*16.;
                self.line03(5,Vector2::new(42.,q.y.clamp(82.,300.)),Vector2::new(598.,q.y.clamp(82.,300.)),7.,warn,0.35,1.25,owner);
                self.line03(5,Vector2::new(p.x.clamp(62.,580.),69.),Vector2::new(p.x.clamp(62.,580.),313.),7.,warn+0.18,0.36,1.25,owner);
            },
            105=>self.ring03(6,e.p,18.,8.,115.,warn,0.88,1.15,owner),
            200=>{for j in -1i32..=1 {
                let q=p+perp03(dir)*(j as f32*34.);
                if self.valid(q,5.){self.disk03(1,q,25.,warn+j.abs() as f32*0.16,1.65,1.,owner);}
            }},
            201=>{for j in -1i32..=1{
                let a=dir.rotated(j as f32*0.26);let q=e.p+a*160.;
                self.line03(7,e.p,Vector2::new(q.x.clamp(43.,597.),q.y.clamp(69.,314.)),8.,warn+j.abs()as f32*0.17,0.62,1.,owner);
            }},
            202=>self.summon_markers03(*e,warn,0,if phase==0{2}else{3}),
            203=>{
                self.ring03(8,e.p,19.,10.,103.,warn,1.12,1.,owner);
                self.ring03(8,e.p,17.,8.,117.,warn+0.47,1.08,1.,owner);
                self.disk03(8,e.p,27.,warn,0.65,1.2,owner);
            },
            204=>{
                let y=(p.y+((s%3)as f32-1.)*19.-25.).clamp(87.,242.);let diry=if (s&1)==0{1.}else{-1.};
                // Sliding root beams leave an open lane in the middle.
                self.move_line03(7,Vector2::new(45.,y),Vector2::new((p.x-43.).clamp(82.,450.),y),9.,Vector2::new(0.,diry*38.),warn,1.05,1.,owner);
                self.move_line03(7,Vector2::new((p.x+43.).clamp(190.,555.),y),Vector2::new(596.,y),9.,Vector2::new(0.,diry*38.),warn,1.05,1.,owner);
            },
            205=>{self.disk03(1,p,31.,warn,1.8,1.,owner);self.disk03(8,p+dir*34.,19.,warn+0.26,0.75,1.,owner);},
            300=>{
                self.sector03(9,e.p,dir,94.,0.93,warn,0.30,1.5,owner);
                self.disk03(9,e.p+dir*54.,24.,warn,0.25,1.4,owner);
            },
            301=>self.ring03(10,e.p,19.,9.,122.,warn,1.02,1.3,owner),
            302=>{for j in -1i32..=1{
                let q=p+perp03(dir)*(j as f32*36.);
                if self.valid(q,6.){self.disk03(2,q,23.,warn+j.abs()as f32*0.16,0.69,1.2,owner);}
            }},
            303=>self.summon_markers03(*e,warn,0,if phase==0{2}else{3}),
            304=>{
                let forward=s&1==0;let x=if forward{47.}else{593.};let vy=if forward{1.}else{-1.};
                let gap=p.y.clamp(123.,254.);
                // One wide molten wall, two sections with a genuine
                // pass-through gap, moving progressively, never teleporting.
                self.move_line03(11,Vector2::new(x,69.),Vector2::new(x,gap-29.),7.5,Vector2::new(vy*126.,0.),warn,4.0,1.25,owner);
                self.move_line03(11,Vector2::new(x,gap+29.),Vector2::new(x,313.),7.5,Vector2::new(vy*126.,0.),warn,4.0,1.25,owner);
            },
            305=>self.sector03(9,e.p,dir,107.,0.92,warn,0.25,1.45,owner),
            306=>{for j in -2i32..=2{
                let q=p+perp03(dir)*(j as f32*31.);
                if self.valid(q,5.){self.disk03(2,q,19.,warn+j.abs()as f32*0.14,0.55,1.2,owner);}
            }},
            400=>self.ring03(13,e.p,25.,8.,68.,warn,0.82,1.,owner),
            401=>{let q=e.p+dir*620.;self.line03(12,e.p,q,6.8,warn,0.54,1.25,owner);},
            402=>{for j in 0..3{self.orbit_hazard03(e.p,52.,j as f32*TAU03/3.+self.t*0.5,1.60,warn+j as f32*0.09,owner);}},
            403=>self.summon_markers03(*e,warn,1,if phase==0{2}else{3}),
            404=>{
                self.line03(14,Vector2::new(42.,p.y.clamp(76.,304.)),Vector2::new(598.,p.y.clamp(76.,304.)),7.5,warn,0.59,1.3,owner);
                self.line03(14,Vector2::new(p.x.clamp(58.,582.),68.),Vector2::new(p.x.clamp(58.,582.),315.),7.5,warn+0.23,0.55,1.3,owner);
            },
            405=>{self.disk03(3,p,27.,warn,1.45,1.,owner);for j in [-1,1]{
                let q=p+perp03(dir)*(j as f32*53.);
                if self.valid(q,5.){self.disk03(3,q,21.,warn+0.25,1.25,1.,owner);}
            }},
            _=>{
                let q=e.p+dir.rotated(0.23)*600.;let q2=e.p+dir.rotated(-0.23)*600.;
                self.line03(12,e.p,q,5.7,warn,0.44,1.15,owner);self.line03(12,e.p,q2,5.7,warn+0.20,0.42,1.15,owner);
            },
        }
    }
    fn finish_enemy_attack03(&mut self,e:&mut Enemy){if self.finish_elite110(e){return;}if self.finish_ensemble113(e){return;}if self.finish_phrase112(e){return;}if self.finish_boss102(e){self.boss_recover110(e);return;}if self.biome03()>=4{self.finish04(e);if e.boss{self.boss_recover110(e);}return;}
        let a=e.aim;let f=self.level03();let rate=self.time_factor03();let p=e.phase;
        match e.attack{
            // The damaging geometry was warned before this instant. Real
            // dash motion and actual projectile emission happen *after* the
            // windup, with the frozen aim, not the current player position.
            1=>e.motion=0.29,2=>self.fan03(*e,a,3,0.14,140.+f*7.,1.,0),
            4=>self.fan03(*e,a,2,0.25,103.+f*6.,1.,1),
            5=>self.volley03(*e,7,92.+f*6.,1.,2,a.angle(),true),
            7=>e.motion=0.32,8=>self.emit03(*e,a,174.+f*8.,1.,1),
            9=>self.fan03(*e,a,3,0.25,155.+f*7.,1.,2),
            10=>e.motion=0.29,
            11=>if e.serial&1==0{self.volley03(*e,6,131.+f*6.,1.,2,a.angle(),true)}else{},
            101=>self.fan03(*e,a,if p==0{5}else{7},0.15,142.+f*7.,1.1,3),
            102=>self.fan03(*e,a,2,0.32,107.+f*6.,1.,0),
            105=>self.volley03(*e,14,115.+f*8.,1.1,3,self.t*0.51+e.z as f32,true),
            200=>self.fan03(*e,a,3,0.25,105.+f*6.,1.,1),
            203=>self.volley03(*e,12,100.+f*7.,1.,3,self.t*0.47+e.z as f32,true),
            205=>self.fan03(*e,a,5,0.23,112.+f*8.,1.,3),
            301=>self.volley03(*e,8,105.+f*7.,1.1,2,a.angle(),true),
            306=>self.fan03(*e,a,5,0.25,132.+f*8.,1.1,3),
            400=>self.volley03(*e,if p==0{10}else{14},129.+f*8.,1.1,3,self.t*0.66+e.z as f32,true),
            402=>self.fan03(*e,a,3,0.24,127.+f*6.,1.,2),
            405=>self.volley03(*e,9,119.+f*7.,1.,3,self.t*0.5,true),
            406=>self.fan03(*e,a,3,0.19,166.+f*7.,1.1,3),
            _=>{},
        }
        e.cool=if e.boss{
            let base=match e.attack{102|202|303|403=>1.48,104|204|304|404=>1.28,105|203|301|400=>1.12,_=>1.22};
            base*rate*if p==0{1.16}else{1.0/BOSS_PHASE2_PACE10}/BOSS_PACE09
        }else{
            let base=match e.attack{0=>1.0,1=>1.25,2=>1.48,3=>1.36,4=>1.52,5=>1.84,6=>1.42,7=>1.22,8=>1.68,9=>1.16,10=>1.33,_=>1.71};
            (base+self.rng.unit()*0.36)*rate/mob_recovery_pace103(e)
        };
        e.wind=0.;e.attack=-1;if e.boss{self.boss_recover110(e);}
    }
    pub(super) fn enemy_update03(&mut self,d:f32){
        if self.enemies.is_empty(){return;}
        self.room_tick112(d);
        self.tick_roles110(d);
        let player=self.p;let biome=self.biome03();let f=self.level03();
        let mut contact=0.0f32;let mut contact_away103=Vector2::ZERO;
        // Keep a stable snapshot so separation has no iteration-order bias.
        let positions:Vec<(Vector2,u32,bool,i32)>=self.enemies.iter().filter(|e|e.hp>0.).map(|e|(e.p,e.z,e.boss,e.k)).collect();
        let n=self.enemies.len();
        for i in 0..n{
            let mut e=self.enemies[i];if e.hp<=0.||music_role113(e)>0{continue;}
            if self.tutorial_stationary1214(&e){e.flash=(e.flash-d).max(0.);e.slow=(e.slow-d).max(0.);e.push114=Vector2::ZERO;self.enemies[i]=e;continue;}
            if miniboss_kind1214(e.k){self.miniboss_tick1214(&mut e,d,&positions);if e.attack!=-2&&e.p.distance_to(player)<miniboss_radius1214(e.k)+4.&&contact<0.72{contact=0.72;contact_away103=player-e.p;}self.enemies[i]=e;continue;}
            let frozen=e.slow>0.;e.slow=(e.slow-d).max(0.);e.flash=(e.flash-d).max(0.);
            let speed_factor=if frozen{if e.boss{0.71}else{0.57}}else{1.};
            let pace=if e.boss{1.}else{mob_move_pace103(&e)};
            if e.boss&&e.phase==0&&e.hp<=e.max*0.5{
                e.follow_count=0;self.cancel_phrase112(e.z,true);e.phase=1;e.wind=0.;e.motion=0.;e.attack=-1;e.cool=0.92;e.serial=0;
                // Cancel old unexecuted attack telegraphs at an actual,
                // harmless phase-change pulse, not damage or lost boss HP.
                self.hazards03.retain(|h|h.owner!=e.z||h.warning<=0.);
                self.ring03(18,e.p,22.,6.,58.,0.28,0.65,0.,e.z);
            }
            let pushed=e.push114.length_squared()>0.04;
            if pushed {
                let step=e.push114*(1.-(-d*23.).exp());
                let dest=if e.boss{
                    // Boss recoil obeys the same body bounds and full
                    // collision radius as its committed locomotion.
                    self.move_at(e.p,self.boss_center09(e.p+step)-e.p,self.boss_move_radius09())
                }else{self.move_at(e.p,step,7.)};
                if dest.distance_to(player)>=e.p.distance_to(player).min(16.) {e.p=dest;}
                // Always decay, including at a blocked wall.
                e.push114-=step;
            }
            self.tick_follow114(&mut e,d);
            let to=player-e.p;let dist=to.length();let dir=if dist>0.1{to/dist}else{e.aim};
            if e.wind>0.{
                e.wind-=d;
                if e.wind<=0.{let code=e.attack;self.finish_enemy_attack03(&mut e);self.queue_follow114(&mut e,code);}
            }else if e.motion>0.{
                e.motion=(e.motion-d*pace).max(0.);
                if e.boss{
                    let q=self.boss_center09(e.anchor);let v=q-e.p;let rem=v.length();
                    if rem>0.6{
                        // Committed boss lunge uses its locked travel speed; chill still slows normal steering/recovery.
                        let step=v.normalized_or_zero()*(lunge_speed102(biome)*d).min(rem);
                        e.p=self.move_at(e.p,step,self.boss_move_radius09());
                    }else{e.motion=0.;}
                }else{
                    let speed=if biome<=3{(if biome==3{280.}else if biome==2{267.}else{244.})+f*11.}else{(match biome{4=>270.,5=>277.,6=>264.,7=>257.,8=>246.,_=>275.})+f*10.};
                    let rem=(e.anchor-e.p).dot(e.aim);
                    if rem>1.{e.p=self.move_at(e.p,e.aim*(speed*d*speed_factor*pace).min(rem),8.);}
                }
                if e.p.distance_to(player)<15.{let hit=if e.boss{BOSS_DMG09}else{MOB_DMG09};if hit>contact{contact=hit;contact_away103=player-e.p;}}
            }else{
                e.cool=(e.cool-d*speed_factor).max(0.);
                let base=self.desired_enemy03(e,dist,dir);let (want,speed)=if e.boss{self.phrase_steer112(e,self.boss_steer110(e,dist,dir,base))}else{self.room_steer112(e,base)};
                let mut sep=Vector2::ZERO;
                for (p0,z,boss,kind) in positions.iter(){
                    if *z==e.z{continue;}
                    let v=e.p-*p0;let r=if e.boss||*boss{(if matches!(biome,4|6|8|9){48.}else{37.})*BODY_SCALE10}else if miniboss_kind1214(*kind){miniboss_radius1214(*kind)+10.}else{18.};let dd=v.length();
                    if dd>0.01&&dd<r{sep+=v.normalized_or_zero()*(1.-dd/r)*0.88;}
                }
                let requested=want+sep;
                if requested.length()>0.01 && (!pushed||e.boss) && e.follow_count==0 {
                    let locomotion115=if e.boss{BOSS_LOCOMOTION115}else{1.};
                    let step=requested.normalized_or_zero()*(speed*d*speed_factor*pace*locomotion115*requested.length().min(1.));
                    if e.boss{
                        let radius=self.boss_move_radius09();
                        let bounded=self.boss_center09(e.p+step)-e.p;
                        let q=self.steer03(e.p,bounded,radius,e.z);
                        // A rotated obstacle-avoidance candidate may leave the
                        // large art bounds; wall-aware move to bounded point.
                        let q=self.boss_center09(q);e.p=self.move_at(e.p,q-e.p,radius);
                    }else{e.p=self.steer03(e.p,step,7.,e.z);}
                }
                if e.cool<=0.&&e.follow_count==0&&self.enemy_ready03(e,e.p.distance_to(player))&&(e.boss||self.room_can_start112(e))&&(!e.boss||self.boss_start110(&mut e)){self.prepare_enemy03(&mut e);}
            }
            if e.boss&&e.p.distance_to(player)<self.boss_contact09()&&BOSS_DMG09>contact{contact=BOSS_DMG09;contact_away103=player-e.p;}
            self.enemies[i]=e;
        }
        if contact>0.{self.hurt_from103(contact,1,contact_away103);}
    }
    fn trap_target03(&mut self)->Option<Vector2>{
        let p=self.p;
        // Traps belong to combat rooms only and are not placed on the door
        // cells. Targeting is always locked before the warning begins.
        for _ in 0..48{
            let a=self.rng.unit()*TAU03;
            let d=30.+self.rng.unit()*62.;
            let q=p+unit03(a)*d;
            if q.x>69.&&q.x<571.&&q.y>82.&&q.y<299.&&self.valid(q,7.){
                return Some(q);
            }
        }
        for i in 0..22{
            let q=Vector2::new(80.+(i%6)as f32*94.,92.+(i/6)as f32*52.);
            if self.valid(q,7.)&&q.distance_to(p)>26.{return Some(q);}
        }
        None
    }
    fn trap_spawn03(&mut self){
        let biome=self.biome03();let f=self.level03();
        let p=if let Some(p)=self.trap_target03(){p}else{return};
        self.trap_serial03=self.trap_serial03.wrapping_add(1);
        match biome{
            0=>{
                self.disk03(0,p,16.,0.85,0.40,1.,0);
                if f>=1.{let q=p+Vector2::new(if self.trap_serial03&1==0{28.}else{-28.},0.);
                    if self.valid(q,7.){self.disk03(0,q,14.,1.03,0.37,1.,0);}}
            },
            1=>self.disk03(1,p,26.+f*1.5,0.94,2.10,1.,0),
            2=>self.disk03(2,p,24.,0.82,0.70,1.2,0),
                        3=>{let a=unit03(self.rng.unit()*TAU03);let q=self.cap_end03(p,a,70.,3.);self.line03(3,p,q,8.0,0.90,1.25,1.,0);},
            4=>self.disk03(19,p,23.+f*0.55,0.91,0.72,1.10,0),
            5=>self.disk03(20,p,22.,0.94,0.51,1.12,0),
            6=>{let a=unit03(self.rng.unit()*TAU03);let q=self.cap_end03(p,a,84.,3.);self.line03(21,p,q,8.0,0.97,1.18,1.05,0);},
            7=>self.disk03(22,p,25.+f*0.7,1.0,1.6,1.,0),
            8=>self.disk03(23,p,26.+f*0.6,0.97,2.48,1.,0),
            _=>self.ring03(24,p,13.,8.,91.,0.92,0.87,1.12,0),
        }
    }
    pub(super) fn trap_update03(&mut self,d:f32){
        if self.unlocked||!self.enemies.iter().any(|e|e.hp>0.){
            self.hazards03.clear();return;
        }
        let alive:Vec<u32>=self.enemies.iter().filter(|e|e.hp>0.).map(|e|e.z).collect();
        let player=self.p;
        let invulnerable=self.inv>0.||self.dash_time>0.;
        let mini_obs=Self::obstacles03(self.shape());
        let mini_cover:Vec<[f32;4]>=if self.hazards03.iter().any(|h|(100..=105).contains(&h.kind)){self.cover_flip_data110().as_slice().chunks_exact(7).map(|a|[a[0],a[1],a[3],a[6]]).collect()}else{vec![]};
        let mut damage=0.0f32;let mut damage_away103=Vector2::ZERO;let mut pull04=Vector2::ZERO;let mut minions:Vec<(Vector2,i32)>=Vec::new();let mut events102:Vec<Event102>=Vec::new();
        for h in &mut self.hazards03{
            if h.fresh{h.fresh=false;continue;}
            if (h.warning>0.||h.kind>=45)&&h.owner!=0&&!alive.contains(&h.owner){h.active=0.;h.warning=0.;continue;}
            let mut t=d;
            if h.warning>0.{
                if h.warning>d{h.warning-=d;continue;}
                t=(d-h.warning).max(0.);
                h.warning=0.;
                if h.spawn_k>=0&&h.end102!=4{minions.push((h.p,h.spawn_k));h.spawn_k=-1;}
            }
            if h.active<=0.{continue;}
            let previous_active=h.active;
            h.active=(h.active-t).max(0.);
            h.hit_cd=(h.hit_cd-d).max(0.);
            if h.kind>=45{
                let ended=h.active<=0.;
                tick_hazard102(h,t.min(previous_active),player,ended,&mut events102);
            }else{
                if h.expand!=0.{h.radius=(h.radius+h.expand*t).max(0.);}
                if h.orbit_r>0.{
                    h.angle+=h.omega*t;if h.shape==1{h.p=h.orbit;h.q=arena_end04(h.orbit,unit03(h.angle));}else{h.p=h.orbit+unit03(h.angle)*h.orbit_r;h.q=h.p;}
                }else if h.velocity.length()>0.0001{h.p+=h.velocity*t;h.q+=h.velocity*t;}
            }
            // True suction in active stationary maelstrom or gravity well:
            // pull competes with the player's movement, is wall-aware, and
            // never suppresses dash escape. Rotating fragments do not pull.
            if h.active>0.&&self.dash_time<=0.&&(h.kind==42||(h.kind==27&&h.orbit_r==0.)||((h.kind==49||h.kind==64)&&h.shape==0)){
                let v=h.p-player;let dist=v.length();let reach=h.radius+25.;
                if dist>0.01&&dist<reach{let strength=match h.kind{42=>63.,49=>58.,64=>56.,_=>52.};pull04+=v.normalized_or_zero()*strength*(1.-dist/reach);}
            }
            if h.active>0.&&h.damage>0.&&!invulnerable&&h.hit_cd<=0.&&h.contains(player)&&(!(100..=105).contains(&h.kind)||(Self::clear_segment03(h.p,player,&mini_obs)&&mini_clear_cover1214(h.p,player,&mini_cover))){
                h.hit_cd=0.82;
                if h.damage>damage{
                    damage=h.damage;
                    let origin=if h.shape==1{let v=h.q-h.p;let l=v.dot(v);h.p+v*(if l>0.0001{((player-h.p).dot(v)/l).clamp(0.,1.)}else{0.})}else{h.p};
                    let away=player-origin;
                    damage_away103=if away.length_squared()>0.0001{away}else if h.velocity.length_squared()>0.0001{h.velocity}else{player-h.p};
                }
            }
        }
        self.hazards03.retain(|h|h.warning>0.||h.active>0.);
        for event in events102{self.event102(event,&alive,&mut minions);}
        for (p,k) in minions{
            let count=self.enemies.iter().filter(|e|!e.boss&&e.hp>0.).count();
            if count>=5{break;}
            let q=if self.free_spawn03(p,8.,24.){Some(p)}else if self.biome03()<=3{self.choose_spawn03(8.,45.)}else{None};
            if let Some(q)=q{let e=self.make_enemy03(q,k,false,true);self.enemies.push(e);}
        }
        if pull04.length()>0.01{self.p=self.move_at(self.p,pull04.normalized_or_zero()*pull04.length().min(73.)*d,6.);}
        if damage>0.{self.hurt_from103(damage,3,damage_away103);}
        if self.rooms[self.room].unwrap().kind==1 {
            self.trap_clock03-=d;
            if self.trap_clock03<=0. {
                self.trap_spawn03();
                self.trap_clock03=(4.45-self.level03()*0.34)+self.rng.unit()*1.14;
            }
        }
    }
    // Packed query for native renderer: 12 floats per element. A warning
    // has warning_left>0 (active_total is stored but no damage is applied).
    // Ring radius advances only after the warning reaches zero.
    pub(super) fn hazards_data03(&self)->PackedFloat32Array{
        let mut v=Vec::with_capacity(self.hazards03.len()*12);
        for h in &self.hazards03{
            if h.warning<=0.&&h.active<=0.{continue;}
            v.extend([h.kind as f32,h.shape as f32,h.p.x,h.p.y,h.q.x,h.q.y,h.radius,h.width,
                h.warning,h.warning_total,h.active,h.active_total]);
        }
        PackedFloat32Array::from(v.as_slice())
    }

    // Expansion biome policies. The existing 0..3 dispatch above is retained
    // intact, including attack tables, hazard codes and its original pacing.
    fn ready04(&self,e:Enemy,d:f32)->bool{
        match (self.biome03(),e.k){
            (4,0)=>d<62.,(4,1)=>d<142.,(4,2)=>d<250.,
            (5,0)=>d<240.,(5,1)=>d<136.,(5,2)=>d<280.,
            (6,0)=>d<250.,(6,1)=>d<158.,(6,2)=>d<235.,
            (7,0)=>d<65.,(7,1)=>d<110.,(7,2)=>d<145.,
            (8,0)=>d<62.,(8,1)=>d<112.,(8,2)=>d<256.,
            (9,0)=>d<270.,(9,1)=>d<180.,_=>d<132.,
        }
    }
    fn desired04(&self,e:Enemy,d:f32,dir:Vector2)->(Vector2,f32){
        let f=self.level03();
        let side=perp03(dir)*(if (e.z&1)==0{1.}else{-1.});
        let wave=(self.t*2.7+e.z as f32*0.71).sin();
        let away=|near:f32,far:f32|if d<near{-1.}else if d>far{1.}else{0.};
        if e.boss{
            let late=e.phase as f32;
            return match self.biome03(){
                4=>(dir*away(63.,116.)+side*(0.39+0.20*wave),27.+f*3.1+late*6.4), // great swimmer
                5=>(dir*away(82.,136.)+side*0.72,34.+f*2.7+late*8.), // masked prowler
                6=>((CENTER+Vector2::new(73.*(self.t*0.49).sin(),46.*(self.t*0.35).cos())-e.p).normalized_or_zero()+side*0.25,28.+f*3.+late*6.),
                7=>(dir*away(44.,92.)+side*0.14,20.+f*2.4+late*5.), // rooted mass
                8=>(dir*away(48.,108.)+side*(0.24+0.14*wave),19.+f*2.8+late*5.5), // crawling mass
                _=>((CENTER+unit03(self.t*0.38)*54.-e.p).normalized_or_zero()+dir*away(74.,138.)*0.38,29.+f*3.0+late*8.0), // nuclear orbit
            }
        }
        match (self.biome03(),e.k){
            // Distinct swimmer, slinking eel and drowned caster.
            (4,0)=>(dir*away(16.,44.)+side*(0.26+0.15*wave),38.+f*4.),
            (4,1)=>(dir*away(41.,112.)+side*(0.77+0.23*wave),55.+f*4.2),
            (4,2)=>(dir*away(118.,158.)+side*0.38,27.+f*2.8),
            // Ritualist marks ground, jackal circles, rigid obelisk casts.
            (5,0)=>(dir*away(89.,137.)+side*0.31,29.+f*3.8),
            (5,1)=>(dir*away(42.,100.)+side*(0.79+0.16*wave),56.+f*4.4),
            (5,2)=>(dir*away(124.,183.)+side*0.11,14.+f*2.9),
            // Small orbit watcher, broad sentinel orbit and dimension wraith.
            (6,0)=>(dir*away(84.,134.)+side*0.93,43.+f*3.8),
            (6,1)=>(dir*away(87.,150.)+side*0.48,24.+f*3.3),
            (6,2)=>(dir*away(52.,124.)+side*(0.67+0.18*wave),47.+f*3.8),
            // Dark young, thorn crawler and corrupted charging beast.
            (7,0)=>(dir*away(17.,48.)+side*0.21,29.+f*3.7),
            (7,1)=>(dir*away(46.,90.)+side*0.41,23.+f*3.7),
            (7,2)=>(dir*away(46.,112.)+side*0.42,49.+f*4.2),
            // Heavy spawn, wriggling larva and projectile spitter.
            (8,0)=>(dir*away(16.,45.)+side*0.12,21.+f*3.7),
            (8,1)=>(dir*away(29.,81.)+side*(0.64+0.20*wave),54.+f*4.2),
            (8,2)=>(dir*away(115.,153.)+side*0.26,25.+f*3.2),
            // Orbiting atomic shard, blind spirit, crawling tendril swarm.
            (9,0)=>(dir*away(96.,146.)+side*(0.87+0.11*wave),48.+f*3.1),
            (9,1)=>(dir*away(61.,124.)+side*(0.38+0.37*wave),31.+f*3.8),
            _=>(dir*away(29.,92.)+side*(0.42+0.16*wave),44.+f*4.),
        }
    }
    fn mark_summon04(&mut self,e:Enemy,warn:f32,k:i32,n:usize,kind:i32){
        let old=self.hazards03.len();self.summon_markers03(e,warn,k,n);
        for h in self.hazards03.iter_mut().skip(old){if h.spawn_k>=0{h.kind=kind;}}
    }
    fn orbit04(&mut self,kind:i32,center:Vector2,r:f32,a:f32,omega:f32,warn:f32,active:f32,rad:f32,damage:f32,owner:u32){
        let p=center+unit03(a)*r;let mut h=Hazard03::new(kind,0,p,p,rad,0.,warn,active,damage,owner);
        h.orbit=center;h.orbit_r=r;h.angle=a;h.omega=omega;self.put_hazard03(h);
    }
    fn spinning_laser04(&mut self,e:Enemy,kind:i32,a:f32,omega:f32,warn:f32,active:f32,radius:f32,damage:f32){
        let dir=unit03(a);let q=arena_end04(e.p,dir);
        // The entire angular sweep is visible BEFORE the actual damaging
        // narrow beam begins to turn. A fixed endpoint never teleports.
        self.sector03(kind,e.p,unit03(a+omega*active*0.5),e.p.distance_to(q),omega.abs()*active*0.5+0.1,warn,0.12,0.,e.z);
        let mut h=Hazard03::new(kind,1,e.p,q,radius,0.,warn,active,damage,e.z);
        h.orbit=e.p;h.orbit_r=700.;h.angle=a;h.omega=omega;self.put_hazard03(h);
    }
    fn pair_marks04(&mut self,kind:i32,p:Vector2,dir:Vector2,radius:f32,warn:f32,active:f32,space:f32,num:i32,owner:u32,damage:f32){
        for j in 0..num{
            let offset=(j as f32-(num-1)as f32*0.5)*space;
            let q=p+perp03(dir)*offset;
            if self.valid(q,5.){self.disk03(kind,q,radius,warn+0.12*(offset.abs()/space),active,damage,owner);}
        }
    }
    fn prepare04(&mut self,e:&mut Enemy){
        let biome=self.biome03();let level=self.level03();let rate=self.time_factor03();
        let p=self.p;let to=p-e.p;let dir=if to.length()>0.25{to.normalized_or_zero()}else{unit03(self.t+e.z as f32)};
        e.aim=dir;e.anchor=p;let s=e.serial;e.serial=e.serial.wrapping_add(1);let owner=e.z;
        if !e.boss{
            let code=biome*3+e.k;e.attack=code;
            let warn=(match code{
                12=>0.67,13=>0.70,14=>0.82,15=>0.80,16=>0.68,17=>0.90,
                18=>0.59,19=>0.83,20=>0.78,21=>0.74,22=>0.85,23=>0.71,
                24=>0.74,25=>0.67,26=>0.82,27=>0.58,28=>0.85,_=>0.73,
            }*rate).max(0.52)/MOB_PACE09;
            e.wind=warn;
            match code{
                12=>{self.sector03(25,e.p,dir,52.,0.78,warn,0.23,1.,owner);}, // deep one lashes
                13=>{let q=self.cap_end03(e.p,dir,106.,6.);self.line03(25,e.p,q,8.,warn,0.28,1.,owner);e.anchor=q;}, // eel darts
                14=>{self.disk03(19,p,22.,warn,0.67,1.,owner);self.sector03(17,e.p,dir,105.,0.26,warn,0.12,0.,owner);}, // drowned incantation
                15=>{self.disk03(20,p,21.,warn,0.47,1.,owner);}, // moving red glyph caster
                16=>{let q=self.cap_end03(e.p,dir,104.,6.);self.line03(30,e.p,q,7.5,warn,0.30,1.,owner);e.anchor=q;}, // jackal shadow charge
                17=>{let q=arena_end04(e.p,dir);self.line03(30,e.p,q,5.5,warn,0.35,1.1,owner);}, // obelisk ray
                18=>{self.sector03(17,e.p,dir,125.,0.52,warn,0.17,0.,owner);}, // orbit burst
                19=>{self.orbit04(31,e.p,34.,self.t+e.z as f32,1.62,warn,1.75,8.,1.,owner);self.orbit04(31,e.p,34.,self.t+e.z as f32+std::f32::consts::PI,1.62,warn,1.75,8.,1.,owner);},
                20=>{let q=self.cap_end03(e.p,dir,92.,6.);self.line03(21,e.p,q,7.,warn,0.25,1.,owner);self.disk03(31,q,15.,warn+0.18,0.43,1.,owner);e.anchor=q;},
                21=>{self.sector03(34,e.p,dir,57.,1.02,warn,0.24,1.1,owner);},
                22=>{self.disk03(22,p,24.,warn,1.6,1.,owner);let q=self.cap_end03(e.p,dir,76.,3.);self.line03(34,e.p,q,7.,warn+0.19,0.44,1.,owner);},
                23=>{let q=self.cap_end03(e.p,dir,110.,6.);self.line03(34,e.p,q,9.,warn,0.40,1.1,owner);e.anchor=q;},
                24=>{self.sector03(37,e.p,dir,51.,0.95,warn,0.31,1.1,owner);},
                25=>{let q=self.cap_end03(e.p,dir,88.,6.);self.line03(38,e.p,q,8.,warn,0.9,1.,owner);e.anchor=q;},
                26=>{self.disk03(38,p,24.+level*0.6,warn,2.1,1.,owner);},
                27=>{self.sector03(17,e.p,dir,150.,0.39,warn,0.14,0.,owner);},
                28=>{self.disk03(42,p,24.,warn,1.25,1.,owner);},
                _=>self.ring03(40,e.p,12.,7.,100.,warn,0.74,1.,owner),
            }
            return;
        }
        let phase=e.phase;
        let code=self.choose_boss_pattern110(*e,s,dir);
        if matches!(code,ENSEMBLE_I113|ENSEMBLE_II113){self.prepare_ensemble113(e,code,dir);return;}if code>=FIRST_PHRASE112{self.prepare_phrase112(e,code,dir);return;}if code>=NEW_FIRST102{self.prepare_boss102(e,NEW_KIND102+code-NEW_FIRST102,dir,p);return;}
        e.attack=code;
        let warn=(match code{
            500=>0.93,501=>0.86,502=>0.99,504=>0.98,505=>1.03,_ if code<600=>0.86,
            600=>0.96,601=>0.87,602=>0.99,603=>0.83,604=>1.02,605=>0.98,_ if code<700=>0.86,
            700=>0.94,701=>0.91,702=>1.04,703=>0.98,704=>1.02,705=>1.09,_ if code<800=>0.98,
            800=>0.99,801=>0.93,802=>0.96,803=>0.86,804=>0.99,805=>1.02,806=>0.98,_ if code<900=>0.88,
            900=>0.94,901=>1.01,902=>0.99,903=>0.86,904=>0.96,905=>1.0,906=>0.93,
            1000=>0.9,1001=>1.02,1002=>1.03,1003=>1.0,1005=>0.99,1006=>1.11,_=>1.03,
        }*rate*if phase==0{1.0}else{0.95}).max(0.62);
        e.wind=warn;
        match code{
            // Cthulhu: lashing tentacles, flooded rings, drowned allies,
            // then rotating teal maelstrom and twin tentacle sweeps.
            500=>{
                for j in -1i32..=1 {
                    let a=dir.rotated(j as f32*0.32);
                    let q=arena_end04(e.p,a);
                    let v=e.p+a*e.p.distance_to(q).min(165.);
                    self.line03(25,e.p,v,9.5,warn+j.abs()as f32*0.14,0.44,1.15,owner);
                }
            },
            501=>self.ring03(26,e.p,19.,10.,112.,warn,1.14,1.2,owner),
            502=>self.mark_summon04(*e,warn,0,if phase==0{2}else{3},16),
            505=>{
                self.disk03(27,p,36.,warn,1.38,1.1,owner);
            },
            504=>{
                // A genuine spiral: four moving currents revolve at
                // different radii and angles, not a reskinned static ring.
                for j in 0..4{
                    let a=j as f32*TAU03/4.+self.t*0.4;
                    self.orbit04(27,e.p,43.+j as f32*13.,a,if j%2==0{1.87}else{1.47},warn+j as f32*0.11,2.35,11.,1.1,owner);
                }
                self.ring03(26,e.p,18.,8.,101.,warn+0.30,1.0,1.1,owner);
            },
            506=>{
                let a=dir.rotated(-0.49);let b=dir.rotated(0.49);
                self.line03(25,e.p,e.p+a*e.p.distance_to(arena_end04(e.p,a)).min(210.),10.,warn,0.52,1.2,owner);
                self.line03(25,e.p,e.p+b*e.p.distance_to(arena_end04(e.p,b)).min(210.),10.,warn+0.21,0.48,1.2,owner);
            },
            // Nyarlathotep: crimson marks and arm fan with purple portals.
            600=>self.pair_marks04(29,p,dir,22.,warn,0.60,38.,3,owner,1.1),
            601=>for j in -1i32..=1{self.sector03(28,e.p,dir.rotated(j as f32*0.74),95.,0.35,warn+j.abs()as f32*0.15,0.29,1.2,owner);},
            602=>self.mark_summon04(*e,warn,0,if phase==0{2}else{3},16),
            603=>self.sector03(17,e.p,dir,157.,0.56,warn,0.16,0.,owner),
            604=>{
                let px=p.x.clamp(80.,560.);let py=p.y.clamp(90.,291.);
                self.line03(30,Vector2::new(45.,(py-54.).clamp(70.,310.)),Vector2::new(595.,(py+54.).clamp(70.,310.)),8.5,warn,0.48,1.3,owner);
                self.line03(30,Vector2::new((px-55.).clamp(44.,595.),70.),Vector2::new((px+55.).clamp(44.,595.),313.),8.5,warn+0.22,0.45,1.3,owner);
            },
            605=>{
                self.pair_marks04(29,p,dir,24.,warn,1.0,44.,3,owner,1.);
                self.mark_summon04(*e,warn+0.22,1,2,16);
            },
            606=>{
                let q=arena_end04(e.p,dir);
                self.line03(30,e.p,q,9.,warn,0.45,1.2,owner);
                self.disk03(29,p,28.,warn+0.28,0.78,1.15,owner);
            },
            // Yog-Sothoth: expanding rings, portal fields and real sweeping
            // beams; next phase adds multiple counter-rotating orbits and
            // a time wave contracting inwards.
            700=>self.ring03(31,e.p,23.,9.,115.,warn,1.1,1.15,owner),
            701=>self.pair_marks04(31,p,dir,23.,warn,1.28,49.,3,owner,1.05),
            702=>self.spinning_laser04(*e,32,dir.angle()-0.47,0.92,warn,0.95,6.6,1.2),
            706=>self.mark_summon04(*e,warn,0,if phase==0{2}else{3},16),
            703=>{
                for j in 0..5{
                    let a=j as f32*TAU03/5.+self.t*0.43;
                    self.orbit04(31,e.p,39.+(j%2)as f32*36.,a,if j%2==0{1.70}else{-1.55},warn+j as f32*0.10,2.35,10.,1.12,owner);
                }
            },
            704=>{
                self.ring03(33,e.p,18.,9.,114.,warn,1.12,1.2,owner);
                self.ring03(33,e.p,122.,9.,-88.,warn+0.58,1.15,1.15,owner);
            },
            705=>{
                self.spinning_laser04(*e,32,dir.angle()-0.58,0.90,warn,1.02,6.7,1.22);
                self.spinning_laser04(*e,32,dir.angle()+2.50,-0.89,warn+0.23,0.94,6.3,1.16);
            },
            // Shub-Niggurath: offspring are real enemies with a dedicated
            // harmless red-brown emergence marker. Roots and thorns grow.
            800=>self.mark_summon04(*e,warn,0,if phase==0{2}else{3},36),
            801=>for j in -1i32..=1{
                let a=dir.rotated(j as f32*0.36);let q=e.p+a*e.p.distance_to(arena_end04(e.p,a)).min(172.);
                self.line03(34,e.p,q,8.0,warn+j.abs()as f32*0.16,0.60,1.15,owner);
            },
            802=>self.pair_marks04(35,p,dir,25.,warn,1.55,38.,3,owner,1.05),
            803=>self.sector03(17,e.p,dir,130.,0.58,warn,0.14,0.,owner),
            804=>{
                self.mark_summon04(*e,warn,1,3,36);
                self.pair_marks04(35,p,dir,23.,warn+0.22,1.20,44.,3,owner,1.05);
            },
            805=>{
                let y=(p.y-36.).clamp(89.,249.);
                let dy=if s&1==0{1.}else{-1.};
                self.move_line03(34,Vector2::new(43.,y),Vector2::new((p.x-38.).clamp(84.,452.),y),10.,Vector2::new(0.,dy*42.),warn,1.28,1.15,owner);
                self.move_line03(34,Vector2::new((p.x+38.).clamp(188.,553.),y),Vector2::new(597.,y),10.,Vector2::new(0.,dy*42.),warn,1.28,1.15,owner);
            },
            806=>{
                self.ring03(35,e.p,16.,8.,105.,warn,1.14,1.1,owner);
                self.disk03(35,p,22.,warn+0.30,1.35,1.,owner);
            },
            807=>self.sector03(34,e.p,dir,108.,0.96,warn,0.36,1.3,owner),
            // Abhoth: sticky dangerous paste, real spawn and many tentacles;
            // pulsating body in the second phase and crawling ooze lanes.
            900=>for j in -1i32..=1{
                let a=dir.rotated(j as f32*0.35);let q=e.p+a*e.p.distance_to(arena_end04(e.p,a)).min(146.);
                self.line03(37,e.p,q,11.,warn+j.abs()as f32*0.16,0.51,1.2,owner);
            },
            901=>self.pair_marks04(38,p,dir,25.,warn,2.24,42.,3,owner,1.,),
            902=>self.mark_summon04(*e,warn,0,if phase==0{2}else{3},16),
            903=>self.sector03(17,e.p,dir,140.,0.6,warn,0.16,0.,owner),
            904=>{
                self.ring03(39,e.p,15.,10.,103.,warn,1.37,1.2,owner);
                self.ring03(39,e.p,18.,9.,111.,warn+0.52,1.19,1.13,owner);
                self.disk03(39,e.p,32.,warn,0.60,1.15,owner);
            },
            905=>{
                let x=if s&1==0{56.}else{584.};let vx=if s&1==0{1.}else{-1.};let y=p.y.clamp(118.,265.);
                self.move_line03(38,Vector2::new(x,73.),Vector2::new(x,y-38.),13.,Vector2::new(vx*82.,0.),warn,3.8,1.10,owner);
                self.move_line03(38,Vector2::new(x,y+38.),Vector2::new(x,310.),13.,Vector2::new(vx*82.,0.),warn,3.8,1.10,owner);
            },
            906=>{
                for j in -1i32..=1{self.sector03(37,e.p,dir.rotated(j as f32*0.56),108.,0.47,warn+j.abs()as f32*0.12,0.41,1.2,owner);}
                self.mark_summon04(*e,warn+0.25,1,1,16);
            },
            // Azathoth: stellar pulses, cosmic beams, and real gravity wells
            // before the nuclear core wakes and spatial fractures intersect.
            1000=>self.ring03(40,e.p,21.,9.,122.,warn,1.18,1.2,owner),
            1001=>{
                self.line03(41,e.p,arena_end04(e.p,dir),7.2,warn,0.55,1.3,owner);
            },
            1002=>{self.disk03(42,p,34.,warn,1.55,1.15,owner);},
            1003=>self.music_summon_cue113(warn),
            1005=>{
                self.disk03(43,e.p,29.,warn,0.55,1.2,owner);
                self.ring03(43,e.p,21.,9.,121.,warn,1.17,1.3,owner);
                self.ring03(43,e.p,25.,8.,119.,warn+0.66,1.15,1.23,owner);
            },
            1006=>{
                let py=p.y.clamp(100.,278.);let px=p.x.clamp(90.,550.);
                self.line03(44,Vector2::new(43.,(py-49.).clamp(69.,315.)),Vector2::new(596.,(py+49.).clamp(69.,315.)),7.5,warn,0.57,1.3,owner);
                self.line03(44,Vector2::new((px+61.).clamp(46.,594.),69.),Vector2::new((px-61.).clamp(46.,594.),313.),7.5,warn+0.29,0.55,1.3,owner);
            },
            _=>{
                self.disk03(42,p,31.,warn,1.65,1.15,owner);
                let q=p+perp03(dir)*56.;if self.valid(q,6.){self.disk03(42,q,26.,warn+0.34,1.12,1.1,owner);}
                self.line03(41,e.p,arena_end04(e.p,dir.rotated(0.35)),6.1,warn+0.20,0.52,1.25,owner);
            },
        }
    }
    fn finish04(&mut self,e:&mut Enemy){
        let a=e.aim;let f=self.level03();let rate=self.time_factor03();let p=e.phase;
        match e.attack{
            13=>e.motion=0.33,14=>self.fan03(*e,a,3,0.17,130.+f*5.5,1.,0),
            15=>self.fan03(*e,a,2,0.24,144.+f*5.,1.,1),16=>e.motion=0.30,17=>{},
            18=>self.fan03(*e,a,4,0.19,153.+f*5.,1.,2),19=>{},20=>e.motion=0.29,
            21=>{},22=>self.emit03(*e,a,117.+f*5.,1.,0),23=>e.motion=0.33,
            24=>{},25=>e.motion=0.31,26=>self.fan03(*e,a,3,0.20,113.+f*4.,1.,1),
            27=>self.fan03(*e,a,4,0.23,160.+f*6.,1.,2),28=>self.emit03(*e,a,124.+f*6.,1.,1),
            29=>self.volley03(*e,7,111.+f*5.,1.,2,a.angle(),true),
            501=>self.fan03(*e,a,4,0.28,121.+f*6.,1.1,2),
            504=>self.volley03(*e,15,126.+f*6.,1.15,3,self.t*0.73,true),
            506=>self.fan03(*e,a,5,0.21,144.+f*6.,1.12,3),
            600=>self.fan03(*e,a,3,0.20,142.+f*5.,1.1,1),
            603=>self.fan03(*e,a,7,0.18,145.+f*5.,1.05,3),
            605=>self.volley03(*e,10,118.+f*7.,1.1,2,self.t*0.43,true),
            606=>self.fan03(*e,a,5,0.18,156.+f*6.,1.14,3),
            700=>self.volley03(*e,12,126.+f*6.,1.12,3,self.t*0.69,true),
            703=>self.volley03(*e,10,133.+f*6.,1.1,2,self.t*0.52,true),
            704=>self.fan03(*e,a,3,0.30,145.+f*5.,1.08,1),
            803=>self.fan03(*e,a,7,0.22,112.+f*6.,1.,3),
            806=>self.volley03(*e,10,107.+f*6.,1.,2,self.t*0.46,true),
            807=>self.emit03(*e,a,149.+f*6.,1.2,1),
            901=>self.fan03(*e,a,3,0.25,110.+f*5.,1.,1),
            903=>self.fan03(*e,a,7,0.20,116.+f*6.,1.1,3),
            904=>self.volley03(*e,12,117.+f*6.,1.12,3,self.t*0.63,true),
            906=>self.fan03(*e,a,4,0.21,134.+f*6.,1.15,2),
            1000=>self.volley03(*e,12,140.+f*6.,1.14,3,self.t*0.76,true),
            1002=>self.fan03(*e,a,3,0.25,158.+f*6.,1.13,1),
            1005=>self.volley03(*e,16,146.+f*5.,1.18,3,self.t*0.83,true),
            1007=>self.fan03(*e,a,5,0.20,160.+f*6.,1.18,3),
            _=>{},
        }
        e.cool=if e.boss{
            let base=match e.attack{
                502|602|605|706|800|804|902|1003=>1.53,
                504|505|604|704|705|805|904|905|1005|1006|1007=>1.31,
                _=>1.19,
            };
            base*rate*if p==0{1.18}else{1.0/BOSS_PHASE2_PACE10}/BOSS_PACE09
        }else{
            let base=match e.attack{
                12|21|24=>1.28,13|16|20|23|25=>1.28,14|15|17|22|26|28=>1.66,
                18|27=>1.21,19|29=>1.57,_=>1.40,
            };
            (base+self.rng.unit()*0.34)*rate/mob_recovery_pace103(e)
        };
        e.wind=0.;e.attack=-1;
    }

}

// Separate authored behavior table and dynamic hazard simulation.
include!("boss_attacks102.rs");

// Ordinary encounter specialists, independent from previous bosses.
include!("enemy_roles110.rs");
include!("room_combat112.rs");

// 0.11 adaptive, bounded boss encounter rotation.
include!("boss_tempo110.rs");

// Native authored multi-beat boss combat and shared body scale.
include!("boss_phrase112.rs");

// Azathoth living musician ensemble and native actual facing.
include!("az_music113.rs");
include!("cadence114.rs");

include!("miniboss1214.rs");
