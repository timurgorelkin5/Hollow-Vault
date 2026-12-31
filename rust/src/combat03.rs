use super::*;

// Combat module v0.3. All gameplay runs on authoritative Rust state; the
// renderer reads the same hit, reflection and destructible records.
#[derive(Clone, Copy)]
pub(super) struct Crate03 { pub(super) p:Vector2, pub(super) hp:f32, pub(super) max:f32, pub(super) k:i32, pub(super) id:u8 }
#[derive(Clone, Copy)]
pub(super) struct CombatFx03 { pub(super) a:Vector2, pub(super) b:Vector2, pub(super) k:i32, pub(super) life:f32, pub(super) max:f32, pub(super) amount:f32 }

#[derive(Clone, Copy)]
struct Spec03 {
    damage:f32, rate:f32, speed:f32, cost:f32, mag:i32, reload:f32, crit:f32,
    pierce:u8, bounce:u8, chain:u8, frost:f32, range:f32, pellets:i32, life:f32,
}
impl Spec03 {
    fn weapon(id:i32,rank:i32)->Self {
        // IDs agree with the 10 existing native weapon sprites.
        let mut s=match id.clamp(0,9) {
            // Rune blade / pistol / high-velocity crossbow.
            0=>Self{damage:3.4,rate:0.36,speed:0.,cost:0.,mag:0,reload:0.,crit:0.12,pierce:0,bounce:0,chain:0,frost:0.,range:43.,pellets:1,life:0.},
            1=>Self{damage:2.5,rate:0.22,speed:350.,cost:0.,mag:8,reload:0.72,crit:0.11,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:2.0},
            2=>Self{damage:5.6,rate:0.58,speed:470.,cost:0.,mag:3,reload:1.04,crit:0.20,pierce:1,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:2.18},
            // Slam with stagger / quick dual knives / branching lightning.
            3=>Self{damage:7.6,rate:0.79,speed:0.,cost:0.,mag:0,reload:0.,crit:0.085,pierce:0,bounce:0,chain:0,frost:0.77,range:64.,pellets:1,life:0.},
            4=>Self{damage:1.95,rate:0.18,speed:0.,cost:0.,mag:0,reload:0.,crit:0.17,pierce:0,bounce:0,chain:0,frost:0.,range:35.,pellets:1,life:0.},
            5=>Self{damage:4.1,rate:0.43,speed:385.,cost:4.,mag:0,reload:0.,crit:0.11,pierce:0,bounce:0,chain:2,frost:0.,range:0.,pellets:1,life:1.75},
            // Ricochet revolver / close-range bone scattergun / chill orb.
            6=>Self{damage:4.6,rate:0.39,speed:390.,cost:0.,mag:6,reload:0.93,crit:0.25,pierce:0,bounce:1,chain:0,frost:0.,range:0.,pellets:1,life:2.4},
            7=>Self{damage:1.75,rate:0.64,speed:315.,cost:0.,mag:4,reload:1.08,crit:0.07,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:6,life:0.64},
            8=>Self{damage:3.25,rate:0.36,speed:265.,cost:3.5,mag:0,reload:0.,crit:0.10,pierce:0,bounce:0,chain:0,frost:1.6,range:0.,pellets:1,life:1.86},
            // Rail: swept collision, each target hit at most once.
            _=>Self{damage:9.8,rate:0.93,speed:650.,cost:5.,mag:2,reload:1.19,crit:0.16,pierce:4,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:1.32},
        };
        let r=rank.clamp(0,3) as usize;
        s.damage*=[1.,1.24,1.51,1.86][r];s.rate*=[1.,0.96,0.91,0.85][r];s.crit+=r as f32*0.025;
        if s.mag>0 && r>=2 {s.mag+=if id==1 {2}else{1};}
        if r>=2 {match id{
            0=>s.range+=7.,1=>s.pierce+=1,2=>{s.pierce+=1;s.frost=0.60;},
            3=>{s.range+=10.;s.frost+=0.43;},4=>s.range+=5.,
            5=>s.chain+=1,6=>s.bounce+=1,7=>s.pellets+=1,
            8=>{s.pierce+=1;s.frost+=0.58;},9=>s.pierce+=2,_=>{}
        }}
        if r==3 {match id{
            0=>s.range+=5.,1=>s.bounce+=1,2=>s.pierce+=1,3=>s.frost+=0.5,
            4=>s.range+=3.,5=>s.chain+=1,6=>{s.bounce+=1;s.crit+=0.05;},
            7=>s.pellets+=1,8=>{s.pierce+=1;s.frost+=0.48;},9=>s.pierce+=2,_=>{}
        }}
        s
    }
}
const REL_HEART03:u32=1<<0;
const REL_DASH03:u32=1<<1;
const REL_BLOOD03:u32=1<<2;
const REL_CRIT03:u32=1<<3;
const REL_CLOCK03:u32=1<<4;
const REL_FROST03:u32=1<<5;
const REL_LINK03:u32=1<<6;
const REL_MIRROR03:u32=1<<7;
const REL_MAGNET03:u32=1<<8;
const REL_POWER03:u32=1<<9;

impl VaultCore {
    fn have03(&self,r:u32)->bool {self.relic&r!=0}
    fn spec03(&self,id:i32,rank:i32)->Spec03 {
        let mut s=Spec03::weapon(id,rank);
        if self.have03(REL_CLOCK03){s.rate*=0.80;s.reload*=0.82;}
        if self.have03(REL_CRIT03){s.crit+=0.17;}
        if self.have03(REL_FROST03)&&s.frost>0.{s.frost*=1.38;}
        if self.have03(REL_POWER03)&&s.cost>0.{s.cost*=0.82;}
        if self.have03(REL_LINK03)&&s.chain>0{s.chain=s.chain.saturating_add(1);}
        s.crit=s.crit.clamp(0.,0.74);s
    }
    fn active_spec03(&self)->Spec03{self.spec03(self.weapon[self.slot],self.rarity[self.slot])}
    pub(super) fn reset_combat03(&mut self){
        self.slot=self.slot.min(1);self.mag=[self.spec03(self.weapon[0],self.rarity[0]).mag,self.spec03(self.weapon[1],self.rarity[1]).mag];
        self.ammo=self.mag[self.slot];self.reload=0.;self.combo=0;self.combo_time=0.;self.next_enemy_id=1;
        self.crates.clear();self.crate_broken=[0;36];self.hit_fx.clear();self.crit_fx=0.;self.reflect_fx=0.;
    }
    pub(super) fn equip_weapon03(&mut self,slot:i32,id:i32,rarity:i32){
        let s=slot.clamp(0,1) as usize;self.weapon[s]=id.clamp(0,9);self.rarity[s]=rarity.clamp(0,3);
        self.mag[s]=self.spec03(self.weapon[s],self.rarity[s]).mag;
        if self.slot==s {self.ammo=self.mag[s];self.reload=0.;self.fire_cd=self.fire_cd.max(0.13);}
    }
    pub(super) fn switch_weapon03(&mut self,slot:i32){
        let n=slot.clamp(0,1)as usize;if n==self.slot{return;}
        self.slot=n;self.ammo=self.mag[n];self.reload=0.;self.fire_cd=self.fire_cd.max(0.09);
    }
    pub(super) fn start_reload03(&mut self){
        let spec=self.active_spec03();
        if self.reload<=0.&&spec.mag>0&&self.mag[self.slot]<spec.mag {self.reload=spec.reload.max(0.16);}
    }
    pub(super) fn grant_relic03(&mut self)->i32{
        // Unique pickups, never waste a reward on a duplicate.
        let available:Vec<i32>=(0..10).filter(|&i| self.relic&(1u32<<i)==0).collect();
        if available.is_empty(){return -1;}
        let id=available[self.rng.range(available.len())];self.relic|=1u32<<id;
        if id==0 {self.max_hp+=2.;self.hp=(self.hp+2.).min(self.max_hp);}
        if id==9 {self.energy=(self.energy+24.).min(100.);}
        self.fx03(self.p,self.p,11,0.58,10.+id as f32);id
    }
    fn fx03(&mut self,a:Vector2,b:Vector2,k:i32,life:f32,amount:f32){
        if self.hit_fx.len()>=160 {self.hit_fx.swap_remove(0);}
        let life=life.max(0.015);self.hit_fx.push(CombatFx03{a,b,k,life,max:life,amount});
    }
    fn combo_hit03(&mut self){ self.combo=(self.combo+1).min(99); self.combo_time=1.85; }
    fn roll_crit03(&mut self,chance:f32)->bool{self.rng.unit()<chance.clamp(0.,0.92)}
    fn clear_segment03(a:Vector2,b:Vector2,obs:&[(f32,f32,f32,f32)])->bool{
        let d=b-a;let n=((d.length()/5.).ceil()as usize).max(1).min(112);
        for j in 1..n{let p=a+d*(j as f32/n as f32);if obs.iter().any(|&(x,y,w,h)|p.x>x&&p.x<x+w&&p.y>y&&p.y<y+h){return false;}}
        true
    }
    fn push_projectile03(&mut self,p:Vector2,dir:Vector2,id:i32,s:Spec03,damage:f32,force_crit:bool){
        if self.bullets.len()>=1000{return;}let v=dir.normalized_or_zero();if v.length()<0.01{return;}
        let crit=force_crit||self.roll_crit03(s.crit);
        self.bullets.push(Bullet{p,v:v*s.speed,life:s.life,damage,hostile:false,k:id,pierce:s.pierce,bounces:s.bounce,crit,last_target:0,hit_lock:0.,chain:s.chain,frost:s.frost,reflected:false,hits:[0;12],hit_count:0});
    }
    fn damage_enemy03(&mut self,idx:usize,base:f32,mut crit:bool,frost:f32,id:i32,origin:Vector2)->f32{
        if idx>=self.enemies.len()||self.enemies[idx].hp<=0. {return 0.;}
        let at=self.enemies[idx].p;
        let chilled=self.enemies[idx].slow>0.025;
        // Chilled enemies become vulnerable to the hunting shard. Crystalline
        // shatter from the frost rod is an explicit damaging interaction.
        if chilled&&self.have03(REL_CRIT03)&&self.have03(REL_FROST03)&&!crit {crit=self.roll_crit03(0.14);}
        let mut damage=base.max(0.);
        if crit{damage*=if self.have03(REL_CRIT03){1.92}else{1.72};}
        if chilled&&self.have03(REL_FROST03)&&crit{damage*=1.18;}
        if id==8&&chilled&&crit{damage*=1.24;}
        let f=if self.have03(REL_FROST03)&&crit{frost.max(0.9)}else{frost};
        let dealt=damage.min(self.enemies[idx].hp.max(0.));
        {
            let e=&mut self.enemies[idx];e.hp-=damage;e.flash=e.flash.max(if crit{0.25}else{0.15});
            if f>0.{e.slow=e.slow.max(if e.boss{f*0.66}else{f});}
        }
        if dealt<=0. {return 0.;}
        self.combo_hit03();
        if crit {
            self.crit_fx=self.crit_fx.max(0.28);
            self.fx03(at,origin,1,0.38,damage);
            if self.have03(REL_BLOOD03){let gain=(dealt*0.055).min(0.30);self.hp=(self.hp+gain).min(self.max_hp);}
            if self.have03(REL_DASH03)&&self.have03(REL_CRIT03){self.dash_cd=(self.dash_cd-0.09).max(0.);}
        }else{self.fx03(at,origin,0,0.18,damage);}
        if f>0. {self.fx03(at,at,5,0.32,f);}
        dealt
    }
    fn chain03(&mut self,origin_index:usize,base:f32,count:u8,obs:&[(f32,f32,f32,f32)]){
        if count==0||origin_index>=self.enemies.len(){return;}
        let mut at=self.enemies[origin_index].p;let mut seen=[0u32;12];seen[0]=self.enemies[origin_index].z;let mut used=1usize;
        let mut dmg=base*0.67;
        for _ in 0..count.min(8){
            let mut next=None;let mut best=if self.have03(REL_LINK03){110.}else{90.};
            for (i,e) in self.enemies.iter().enumerate(){if e.hp<=0.||seen[..used].contains(&e.z){continue;}
                let dist=e.p.distance_to(at);if dist<best&&Self::clear_segment03(at,e.p,obs){best=dist;next=Some(i);}}
            let i=match next{Some(i)=>i,None=>break};let next_at=self.enemies[i].p;seen[used]=self.enemies[i].z;used+=1;
            let f=if self.have03(REL_LINK03)&&self.have03(REL_FROST03){0.85}else{0.};
            self.fx03(at,next_at,4,0.25,dmg);self.damage_enemy03(i,dmg,false,f,5,at);
            at=next_at;dmg*=0.78;
        }
    }
    fn seed_crate03(seed:u64)->u64 {
        // Stable per room, independent of global combat RNG and entry door.
        let mut x=seed.wrapping_add(0x9E3779B97F4A7C15);x=(x^(x>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
        x=(x^(x>>27)).wrapping_mul(0x94D049BB133111EB);x^(x>>31)
    }
    pub(super) fn populate_crates03(&mut self){
        self.crates.clear();self.hit_fx.clear();
        let kind=self.rooms[self.room].unwrap().kind;
        let key=(self.seed as u64)^((self.floor as u64+1)<<54)^((self.room as u64+3)*129_187);
        // Keep entry, merchant and interaction lanes completely clear.
        let count=match kind{1=>3+(Self::seed_crate03(key)%4) as u8,4=>2,5|2|6=>2,0=>1,_=>0};
        let doors=[Vector2::new(320.,76.),Vector2::new(591.,188.),Vector2::new(320.,307.),Vector2::new(49.,188.)];
        let broken=self.crate_broken[self.room];let mut accepted:Vec<Vector2>=Vec::with_capacity(count as usize);
        for id in 0..count{
            let mut placed=None;
            for k in 0..52 {
                let h=Self::seed_crate03(key^((id as u64+1)*1_178_537)^((k+1)as u64*24_811));
                let p=Vector2::new(70.+(h%500)as f32,83.+((h>>16)%216)as f32);
                if self.valid(p,13.)&&p.distance_to(CENTER)>56.&&doors.iter().all(|v|p.distance_to(*v)>55.)
                    &&accepted.iter().all(|v|p.distance_to(*v)>31.){placed=Some((p,h));break;}
            }
            if let Some((p,h))=placed{accepted.push(p);
                if broken&(1u64<<id)!=0{continue;}
                let k=match (h>>32)%10 {0..=4=>0,5..=8=>1,_=>2};
                let max=match k{0=>3.4,1=>2.0,_=>4.8}+self.floor as f32*0.25;
                self.crates.push(Crate03{p,hp:max,max,k,id});
            }
        }
    }
    fn hit_crate03(&mut self,i:usize,damage:f32,origin:Vector2){
        if i>=self.crates.len()||self.crates[i].hp<=0.{return;}
        let c=self.crates[i];self.crates[i].hp-=damage;
        if self.crates[i].hp>0.{self.fx03(c.p,origin,0,0.12,damage);return;}
        self.crate_broken[self.room]|=1u64<<c.id;self.fx03(c.p,origin,6,0.62,damage);
        match c.k{
            0=>{self.drops.push(Drop{p:c.p,k:0});if self.rng.range(3)==0{self.drops.push(Drop{p:c.p+Vector2::new(6.,-5.),k:0});}},
            1=>{self.drops.push(Drop{p:c.p,k:1});if self.rng.range(4)==0{self.drops.push(Drop{p:c.p+Vector2::new(5.,3.),k:2});}},
            _=>{self.drops.push(Drop{p:c.p,k:0});self.drops.push(Drop{p:c.p+Vector2::new(-6.,3.),k:1});
                let r=self.rng.range(16);
                if r==0{self.drops.push(Drop{p:c.p+Vector2::new(6.,2.),k:4});}
                else if r<=4{self.drops.push(Drop{p:c.p+Vector2::new(6.,2.),k:3});}
            }
        }
    }
    fn swing03(&mut self,dir:Vector2,len:f32,damage:f32,all:bool,reflect:bool,crit_chance:f32,frost:f32,id:i32,force_crit:bool){
        let at=self.p;let facing=dir.normalized_or_zero();let obs=Self::obstacles(self.shape());let extent=len;
        if all {self.fx03(at,at,10,0.32,len);} else {self.fx03(at,at+facing*len,2,0.19,len);}
        let mut hits=0;
        for i in 0..self.enemies.len(){
            let e=self.enemies[i];if e.hp<=0.{continue;}let v=e.p-at;
            if v.length()>extent+if e.boss{19.}else{0.}||(!all&&v.normalized_or_zero().dot(facing)<0.20)||!Self::clear_segment03(at,e.p,&obs){continue;}
            let crit=force_crit||self.roll_crit03(crit_chance);if self.damage_enemy03(i,damage,crit,frost,id,at)>0.{hits+=1;}
            if crit&&self.have03(REL_LINK03){self.chain03(i,damage,1,&obs);}
        }
        for i in 0..self.crates.len(){let c=self.crates[i];let v=c.p-at;
            if c.hp>0.&&v.length()<extent+8.&&(all||v.normalized_or_zero().dot(facing)>0.20)&&Self::clear_segment03(at,c.p,&obs){self.hit_crate03(i,damage,at);}}
        if reflect {
            let mut reflected=0usize;
            for i in 0..self.bullets.len(){let mut b=self.bullets[i];if !b.hostile||b.life<=0.{continue;}let delta=b.p-at;
                if delta.length()>len||(!all&&delta.normalized_or_zero().dot(facing)<0.16)||!Self::clear_segment03(at,b.p,&obs){continue;}
                let mut out=if all{delta.normalized_or_zero()}else{(facing*0.78+delta.normalized_or_zero()*0.22).normalized_or_zero()};
                if out.length()<0.01{out=facing;}
                b.p+=out*3.0;b.v=out*(b.v.length()*1.14).max(270.);
                b.hostile=false;b.k=id.clamp(0,9);b.life=1.45;b.damage=(damage*0.60+b.damage*1.35).max(2.4);
                b.pierce=if self.have03(REL_MIRROR03){1}else{0};b.bounces=0;b.chain=0;b.frost=0.;b.reflected=true;
                b.last_target=0;b.hit_lock=0.;b.hits=[0;12];b.hit_count=0;b.crit=self.have03(REL_MIRROR03)&&self.roll_crit03(0.33);
                if self.have03(REL_MIRROR03){b.damage*=1.35;}
                self.bullets[i]=b;reflected+=1;self.fx03(at,b.p+out*18.,3,0.22,b.damage);
            }
            if reflected>0 {
                self.reflect_fx=0.33;self.combo_hit03();
                if self.have03(REL_MIRROR03){self.armor=(self.armor+(reflected as f32*0.34).min(1.0)).min(3.0);}
                if self.have03(REL_MIRROR03)&&self.have03(REL_DASH03){self.dash_cd=(self.dash_cd-0.18).max(0.0);}
            }
        }
        if hits>0&&id==3 {self.skill_fx=self.skill_fx.max(0.20);}
    }
    pub(super) fn player_attack03(&mut self,aim:Vector2,fire:bool,skill:bool,d:f32){
        let mut dir=aim.normalized_or_zero();if dir.length()<0.01{dir=Vector2::RIGHT;}
        self.combo_time=(self.combo_time-d).max(0.);if self.combo_time<=0.{self.combo=0;}
        self.crit_fx=(self.crit_fx-d).max(0.);self.reflect_fx=(self.reflect_fx-d).max(0.);
        for fx in &mut self.hit_fx {fx.life-=d;}self.hit_fx.retain(|fx|fx.life>0.);
        // All heroes regenerate slowly; the energy relic actually changes
        // their long-term spell economy rather than just its icon.
        self.energy=(self.energy+d*(if self.have03(REL_POWER03){3.05}else{0.95})).min(100.);
        if self.reload>0.{self.reload=(self.reload-d).max(0.);if self.reload<=0.{let cap=self.active_spec03().mag;self.mag[self.slot]=cap;}}
        self.ammo=self.mag[self.slot].max(0);
        let id=self.weapon[self.slot].clamp(0,9);let rank=self.rarity[self.slot].clamp(0,3);let s=self.active_spec03();
        if fire&&self.fire_cd<=0.&&self.reload<=0. {
            if s.mag>0&&self.mag[self.slot]<=0{self.start_reload03();}
            else if self.energy+0.001>=s.cost{
                self.fire_cd=s.rate;self.energy=(self.energy-s.cost).max(0.);
                if s.mag>0{self.mag[self.slot]-=1;self.ammo=self.mag[self.slot];}
                let finish=self.combo_time>0.&&self.combo>=2&&self.combo%3==2;
                if id==0||id==3||id==4{
                    let (range,damage,wide,reflection)=match id {
                        0=>(s.range+if finish{9.}else{0.},s.damage*if finish{1.45}else{1.},false,true),
                        3=>(s.range,s.damage,true,rank>=2||finish),
                        _=>(s.range+if finish{5.}else{0.},s.damage*if finish{1.8}else{1.},false,finish||rank==3),
                    };
                    self.swing03(dir,range,damage,wide,reflection,s.crit,s.frost,id,false);
                    self.skill_fx=self.skill_fx.max(if id==3{0.26}else{0.15});
                    // High-grade runes release their own spectral edge on
                    // a real combo finisher; an upgraded knife casts a shard.
                    if finish&&((id==0&&rank>=2)||(id==4&&rank==3)){
                        let mut edge=s;edge.speed=360.;edge.life=0.46;edge.pierce=if id==0{2}else{0};edge.bounce=0;edge.chain=0;
                        self.push_projectile03(self.p+dir*12.,dir,id,edge,damage*0.73,true);
                        self.fx03(self.p,self.p+dir*47.,9,0.22,damage);
                    }
                } else {
                    self.fx03(self.p+dir*7.,self.p+dir*20.,if id==9{7}else{8},if id==9{0.18}else{0.10},id as f32);
                    for i in 0..s.pellets{
                        let angle=if id==7 {(i as f32-(s.pellets-1)as f32*0.5)*0.115}else{0.};
                        let a=dir.rotated(angle);let mut shot=s;
                        // The two central legendary scattergun pellets can
                        // travel through one additional enemy.
                        if id==7&&rank==3&&(i==s.pellets/2||i+1==s.pellets/2){shot.pierce=1;}
                        self.push_projectile03(self.p+a*10.,a,id,shot,s.damage,false);
                    }
                }
                if s.mag>0&&self.mag[self.slot]<=0{self.start_reload03();}
            }else{self.fire_cd=0.09;}
        }
        if skill&&self.skill_cd<=0. {
            self.skill_cd=(match self.hero{0=>5.4,1=>5.8,2=>6.7,3=>7.2,_=>5.0})*(if self.have03(REL_CLOCK03){0.85}else{1.});
            self.skill_fx=0.50;
            let dmg_scale=[1.,1.09,1.20,1.35][rank as usize];
            match self.hero{
                0=>{
                    self.swing03(dir,77.,7.1*dmg_scale,false,true,0.23,0.,0,false);
                    let mut edge=Spec03::weapon(2,0);edge.speed=415.;edge.life=0.70;edge.pierce=3;edge.chain=0;edge.frost=0.;
                    self.push_projectile03(self.p+dir*13.,dir,0,edge,8.0*dmg_scale,false);
                    self.fx03(self.p,self.p+dir*82.,9,0.35,8.0*dmg_scale);
                },
                1=>{
                    let mut bolt=Spec03::weapon(2,0);bolt.speed=500.;bolt.life=1.2;bolt.pierce=1;
                    for i in 0..7{let v=dir.rotated((i as f32-3.)*0.085);self.push_projectile03(self.p+v*9.,v,2,bolt,3.8*dmg_scale,true);}
                    self.crit_fx=0.38;self.fx03(self.p,self.p+dir*55.,9,0.27,7.);
                },
                2=>{
                    let at=self.p;let dur=if self.have03(REL_FROST03){3.6}else{2.6};let obs=Self::obstacles(self.shape());
                    self.fx03(at,at,5,0.65,103.);
                    for i in 0..self.enemies.len(){let e=self.enemies[i];if e.hp>0.&&e.p.distance_to(at)<103.&&Self::clear_segment03(at,e.p,&obs){self.damage_enemy03(i,4.7*dmg_scale,false,dur,8,at);}}
                    for b in &mut self.bullets{if b.hostile&&b.p.distance_to(at)<110.{b.v*=0.38;b.life=b.life.min(2.8);}}
                },
                3=>{
                    self.armor=3.;self.inv=self.inv.max(0.46);self.swing03(dir,86.,10.5*dmg_scale,true,true,0.14,0.90,3,false);
                },
                _=>{
                    self.dash_time=0.26;self.inv=self.inv.max(0.4);self.dash_v=dir;
                    self.swing03(dir,92.,7.8*dmg_scale,false,true,0.30,0.,4,false);
                    let mut shade=Spec03::weapon(2,0);shade.speed=435.;shade.life=0.34;shade.pierce=2;
                    self.push_projectile03(self.p+dir*11.,dir,4,shade,5.4*dmg_scale,true);
                    self.fx03(self.p,self.p+dir*96.,9,0.40,9.);
                }
            }
        }
        self.crates.retain(|c|c.hp>0.);
    }
    fn block_normal03(prev:Vector2,q:Vector2,obs:&[(f32,f32,f32,f32)])->Option<Vector2>{
        let mut n=Vector2::ZERO;
        if q.x<30.{n.x=1.;}else if q.x>610.{n.x=-1.;}
        if q.y<50.{n.y=1.;}else if q.y>330.{n.y=-1.;}
        if n.length()>0.01{return Some(n);}
        for &(x,y,w,h) in obs{
            if q.x<=x||q.x>=x+w||q.y<=y||q.y>=y+h{continue;}
            if prev.x<=x{ return Some(Vector2::new(-1.,0.));}
            if prev.x>=x+w{ return Some(Vector2::new(1.,0.));}
            if prev.y<=y{ return Some(Vector2::new(0.,-1.));}
            if prev.y>=y+h{ return Some(Vector2::new(0.,1.));}
            let sides=[q.x-x,x+w-q.x,q.y-y,y+h-q.y];let mut k=0;
            for j in 1..4{if sides[j]<sides[k]{k=j;}}
            return Some(match k{0=>Vector2::new(-1.,0.),1=>Vector2::new(1.,0.),2=>Vector2::new(0.,-1.),_=>Vector2::new(0.,1.)});
        }None
    }
    pub(super) fn projectiles03(&mut self,d:f32){
        let obs=Self::obstacles(self.shape());let count=self.bullets.len();
        // Swept motion: even the 650 px/s rail crosses no more than 4.5 px
        // per collision test. Stable target IDs prevent repeat damage while
        // a pierced projectile is still inside an enemy.
        for i in 0..count{
            let mut b=self.bullets[i];b.life-=d;b.hit_lock=(b.hit_lock-d).max(0.);
            let begin=b.p;
            if b.life<=0.{self.bullets[i]=b;continue;}
            let n=((b.v.length()*d/4.5).ceil()as usize).max(1).min(24);let step=d/n as f32;
            for _ in 0..n{
                if b.life<=0.{break;}
                let prev=b.p;let q=prev+b.v*step;
                if let Some(normal)=Self::block_normal03(prev,q,&obs){
                    if !b.hostile&&b.bounces>0 {
                        if normal.x.abs()>0.01{b.v.x*=-1.;}if normal.y.abs()>0.01{b.v.y*=-1.;}
                        b.p=prev+normal*0.45;b.bounces-=1;b.damage*=0.90;b.life-=0.035;
                        self.fx03(q,prev,0,0.22,b.damage);
                    }else{b.life=0.;}continue;
                }
                b.p=q;
                // Breakables absorb projectiles on the same authoritative
                // positions the renderer shows. Only a genuinely destroyed
                // crate may be penetrated by an already-piercing shot.
                let crate_idx=self.crates.iter().position(|c|c.hp>0.&&b.p.distance_to(c.p)<if c.k==2{11.}else{9.5});
                if let Some(ci)=crate_idx{
                    self.hit_crate03(ci,b.damage,prev);
                    if !b.hostile&&self.crates[ci].hp<=0.&&b.pierce>0{b.pierce-=1;b.damage*=0.92;}
                    else{b.life=0.;}continue;
                }
                if b.hostile{
                    if b.p.distance_to(self.p)<8.6{self.hurt(b.damage.max(0.1),2);b.life=0.;}
                }else{
                    let mut best=None;let mut nearest=f32::MAX;
                    let hits=b.hit_count.min(12)as usize;
                    for (j,e) in self.enemies.iter().enumerate(){
                        if e.hp<=0.||b.hits[..hits].contains(&e.z){continue;}
                        let dist=b.p.distance_to(e.p);
                        if dist<if e.boss{25.}else{11.4}&&dist<nearest{nearest=dist;best=Some(j);}
                    }
                    if let Some(j)=best{
                        let z=self.enemies[j].z;
                        if hits>=12 {b.life=0.;continue;}
                        b.hits[hits]=z;b.hit_count+=1;b.last_target=z;b.hit_lock=0.16;
                        let dealt=self.damage_enemy03(j,b.damage,b.crit,b.frost,b.k,prev);
                        let chain=b.chain.saturating_add(if b.crit&&self.have03(REL_LINK03){1}else{0});
                        if dealt>0.&&chain>0 {self.chain03(j,b.damage,chain,&obs);}
                        if b.reflected&&self.have03(REL_MIRROR03)&&dealt>0.{self.armor=(self.armor+0.12).min(3.);}
                        if b.pierce>0{b.pierce-=1;b.damage*=0.94;}else{b.life=0.;}
                    }
                }
            }
            if !b.hostile&&b.k==9&&begin.distance_to(b.p)>1.0{self.fx03(begin,b.p,7,0.13,b.damage);}
            self.bullets[i]=b;
        }
        self.bullets.retain(|b|b.life>0.);self.crates.retain(|c|c.hp>0.);
    }
    pub(super) fn defeated03(&mut self,p:Vector2){
        self.kill+=1;
        self.drops.push(Drop{p,k:0});
        if self.rng.range(3)==0{self.drops.push(Drop{p:p+Vector2::new(6.,0.),k:1});}
        if self.rng.range(18)==0{self.drops.push(Drop{p:p+Vector2::new(-4.,5.),k:2});}
        if self.have03(REL_BLOOD03)&&self.kill%4==0{
            let heal=if self.have03(REL_HEART03){0.85}else{0.65};
            self.hp=(self.hp+heal).min(self.max_hp);self.fx03(p,self.p,11,0.33,heal);
        }
    }
    pub(super) fn collect_drops03(&mut self,d:f32){
        let p=self.p;let radius=if self.have03(REL_MAGNET03){82.}else{36.};let speed=if self.have03(REL_MAGNET03){165.}else{110.};
        let mut i=0;
        while i<self.drops.len(){
            let v=p-self.drops[i].p;
            if v.length()<radius {self.drops[i].p+=v.normalized_or_zero()*(speed*d).min(v.length());}
            if self.drops[i].p.distance_to(p)<10.{
                let item=self.drops.swap_remove(i);
                match item.k{
                    0=>self.coins+=1,
                    1=>self.energy=(self.energy+if self.have03(REL_POWER03){10.}else{7.}).min(100.),
                    2=>self.hp=(self.hp+if self.have03(REL_HEART03){1.4}else{1.0}).min(self.max_hp),
                    3=>self.armor=(self.armor+0.8).min(3.),
                    4=>{if self.grant_relic03()<0{self.coins+=6;self.energy=(self.energy+15.).min(100.);}},
                    _=>{}
                }
                self.fx03(item.p,p,11,0.23,item.k as f32);
            }else{i+=1;}
        }
    }
    pub(super) fn combat_data03_impl(&self)->PackedFloat32Array{
        let s=self.active_spec03();PackedFloat32Array::from(&[self.rarity[0]as f32,self.rarity[1]as f32,s.mag as f32,
            self.combo as f32,self.combo_time,s.crit*100.,self.crit_fx,self.reflect_fx,self.relic as f32,s.damage,s.rate,s.cost][..])
    }
    pub(super) fn crate_data03_impl(&self)->PackedFloat32Array{
        let mut v=Vec::with_capacity(self.crates.len()*6);for c in &self.crates{if c.hp>0.{v.extend([c.p.x,c.p.y,c.hp,c.max,c.k as f32,c.id as f32]);}}
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn combat_fx_data03_impl(&self)->PackedFloat32Array{
        let mut v=Vec::with_capacity(self.hit_fx.len()*8);for f in &self.hit_fx{v.extend([f.a.x,f.a.y,f.b.x,f.b.y,f.k as f32,f.life,f.max,f.amount]);}
        PackedFloat32Array::from(v.as_slice())
    }
}
