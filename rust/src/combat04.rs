use super::*;

// Physical recoil per accepted shot; no damage, speed, magazine or fire-rate
// changes. Distances are native room pixels, never screen-space camera offsets.
fn recoil_spec122(id:i32,rank:i32,power:f32)->(f32,f32,f32){
    let r=rank.clamp(0,3) as f32;
    match id{
        27|28|29=>(2.0+0.15*r,0.12,0.42),
        30|37|39|40|41|43|44=>(2.8+0.18*r,0.14,0.42),
        31=>(8.8+0.25*r,0.18,0.32),32=>(11.5+0.40*r,0.215,0.28),33=>(12.8+0.45*r,0.24,0.27),
        34=>(1.8,0.11,0.42),35=>(10.0+0.35*r,0.23,0.29),36=>(9.4+0.35*r,0.22,0.30),42=>(1.8,0.10,0.42),
        45|47=>(5.4*power.clamp(0.4,1.),0.17,0.38),
        46=>(8.5*power.clamp(0.4,1.),0.20,0.32),48=>(8.2*power.clamp(0.4,1.),0.19,0.34),
        49=>(13.8*power.clamp(0.4,1.),0.25,0.28),50=>(12.1*power.clamp(0.4,1.),0.24,0.28),
        7=>(11.0+0.40*r,0.210,0.28), // bone scattergun
        9=>(12.5+0.45*r,0.235,0.28), // rail cannon
        19=>(10.8+0.40*r,0.215,0.29), // caustic launcher
        15=>{
            let p=power.clamp(0.,1.);
            ((14.5+0.45*r)*p,0.180+0.070*p,0.25+0.02*(1.-p))
        }
        2=>(6.0+0.20*r,0.160,0.35), // repeater / crossbow
        10=>(6.7+0.20*r,0.175,0.34), // tide trident
        12=>(7.0+0.20*r,0.180,0.34), // gate prism
        5|8|14|17=>(2.8,0.130,0.42), // light magic, unchanged
        _=>(3.6,0.130,0.42), // ordinary pistols/light ranged, unchanged
    }
}

// Combat module v0.4. All gameplay runs on authoritative Rust state; the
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
        // IDs 0..9 preserve the original arsenal. 10..15 are the six
        // later mythos relic weapons, each with a distinct projectile/arc.
        let mut s=match id.clamp(0,crate::melee126::MAX_WEAPON126) {
            // Rune blade (loot) and Kaine's black katana (personal starter).
            // Same stats; katana reach is applied after grade bonuses below.
            0|16=>Self{damage:3.2,rate:0.34,speed:0.,cost:0.,mag:0,reload:0.,crit:0.12,pierce:0,bounce:0,chain:0,frost:0.,range:43.,pellets:1,life:0.},
            1=>Self{damage:2.5,rate:0.22,speed:350.,cost:0.,mag:8,reload:0.72,crit:0.11,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:2.0},
            2=>Self{damage:5.0,rate:0.51,speed:470.,cost:0.,mag:4,reload:1.0,crit:0.20,pierce:1,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:2.18},
            // Slam with stagger / quick dual knives / branching lightning.
            3=>Self{damage:7.2,rate:0.74,speed:0.,cost:0.,mag:0,reload:0.,crit:0.085,pierce:0,bounce:0,chain:0,frost:0.77,range:64.,pellets:1,life:0.},
            4=>Self{damage:1.8,rate:0.17,speed:0.,cost:0.,mag:0,reload:0.,crit:0.17,pierce:0,bounce:0,chain:0,frost:0.,range:35.,pellets:1,life:0.},
            5=>Self{damage:3.85,rate:0.41,speed:385.,cost:3.1,mag:6,reload:1.05,crit:0.11,pierce:0,bounce:0,chain:2,frost:0.,range:0.,pellets:1,life:1.75},
            // Ricochet revolver / close-range bone scattergun / chill orb.
            6=>Self{damage:4.6,rate:0.39,speed:390.,cost:0.,mag:6,reload:0.93,crit:0.25,pierce:0,bounce:1,chain:0,frost:0.,range:0.,pellets:1,life:2.4},
            7=>Self{damage:1.45,rate:0.60,speed:315.,cost:0.,mag:4,reload:1.08,crit:0.07,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:6,life:0.64},
            8=>Self{damage:3.25,rate:0.36,speed:265.,cost:3.5,mag:7,reload:0.90,crit:0.10,pierce:0,bounce:0,chain:0,frost:1.6,range:0.,pellets:1,life:1.86},
            // Rail: swept collision, each target hit at most once.
            9=>Self{damage:8.4,rate:0.90,speed:650.,cost:4.5,mag:2,reload:1.12,crit:0.16,pierce:4,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:1.32},
            // Tide trident: three piercing, physical pressure waves.
            10=>Self{damage:3.4,rate:0.52,speed:350.,cost:4.7,mag:5,reload:1.10,crit:0.13,pierce:2,bounce:0,chain:0,frost:0.,range:0.,pellets:3,life:1.55},
            // Sceptre of masks: opposed cursed bolts become stronger on the
            // finite ricochets. No bullets may strike a target twice.
            11=>Self{damage:4.0,rate:0.54,speed:365.,cost:3.4,mag:5,reload:1.12,crit:0.19,pierce:0,bounce:2,chain:0,frost:0.,range:0.,pellets:2,life:2.55},
            // Gate prism refracts into three fast beams with cold chains.
            12=>Self{damage:3.15,rate:0.64,speed:485.,cost:5.7,mag:4,reload:1.25,crit:0.13,pierce:0,bounce:0,chain:1,frost:1.0,range:0.,pellets:3,life:1.15},
            // Thorn lash: broad directional melee, not a circle slam.
            13=>Self{damage:4.9,rate:0.46,speed:0.,cost:0.,mag:0,reload:0.,crit:0.15,pierce:0,bounce:0,chain:0,frost:0.25,range:66.,pellets:1,life:0.},
            // Abhoth staff: corrosive parent bolt bursts into three
            // short-lived slowing fragments on an actual impact.
            14=>Self{damage:4.9,rate:0.49,speed:290.,cost:4.2,mag:5,reload:1.12,crit:0.12,pierce:0,bounce:0,chain:0,frost:1.15,range:0.,pellets:1,life:1.65},
            // Nuclear-chaos core: held charge, one deliberate star, then
            // short nova shrapnel. It is not a rail/piercing beam.
            15=>Self{damage:12.5,rate:0.75,speed:255.,cost:10.4,mag:0,reload:0.,crit:0.12,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:1.85},
            17=>Self{damage:4.0,rate:0.44,speed:320.,cost:3.8,mag:6,reload:1.0,crit:0.11,pierce:0,bounce:0,chain:0,frost:1.45,range:0.,pellets:1,life:1.8},
            18=>Self{damage:4.8,rate:0.48,speed:0.,cost:0.,mag:0,reload:0.,crit:0.13,pierce:0,bounce:0,chain:0,frost:0.,range:58.,pellets:1,life:0.},
            19=>Self{damage:3.2,rate:0.86,speed:220.,cost:0.,mag:3,reload:1.35,crit:0.10,pierce:0,bounce:0,chain:0,frost:0.65,range:0.,pellets:1,life:1.7},
            20=>Self{damage:3.8,rate:0.30,speed:410.,cost:0.,mag:4,reload:1.0,crit:0.14,pierce:0,bounce:0,chain:0,frost:0.,range:0.,pellets:1,life:1.9},
            21..=26=>{
                let m=crate::melee126::melee_spec126(id).unwrap();
                Self{damage:m.damage,rate:m.rate,speed:0.,cost:0.,mag:0,reload:0.,crit:m.crit,pierce:0,bounce:0,chain:0,frost:m.slow,range:m.range,pellets:1,life:0.}
            },
            27..=50=>{
                let m=crate::weapon129::weapon129(id).unwrap();
                Self{damage:m.damage,rate:m.rate,speed:m.speed,cost:m.cost,mag:m.mag,reload:m.reload,crit:m.crit,pierce:m.pierce,bounce:m.bounce,chain:m.chain,frost:m.frost,range:m.range,pellets:m.pellets,life:m.life}
            },
            _=>unreachable!(),
        };
        let r=rank.clamp(0,3) as usize;
        s.damage*=[1.,1.24,1.51,1.86][r];s.rate*=[1.,0.96,0.91,0.85][r];s.crit+=r as f32*0.025;
        if s.mag>0 && r>=2 && (id<27||crate::weapon129::grade_mag129(id)) {s.mag+=if id==1 {2}else{1};}
        if r>=2 {match id{
            0|16=>s.range+=7.,1=>s.pierce+=1,2=>{s.pierce+=1;s.frost=0.60;},
            3=>{s.range+=10.;s.frost+=0.43;},4=>s.range+=5.,
            5=>s.chain+=1,6=>s.bounce+=1,7=>s.pellets+=1,
            8=>{s.pierce+=1;s.frost+=0.58;},9=>s.pierce+=2,
            10=>s.pierce+=1,11=>s.bounce+=1,12=>{s.chain+=1;s.frost+=0.35;},13=>{s.range+=8.;s.frost+=0.28;},14=>s.frost+=0.34,15=>s.life+=0.25,17=>s.frost+=0.28,18=>s.range+=5.,19=>s.frost+=0.30,20=>s.mag+=1,_=>{}
        }}
        if r==3 {match id{
            0|16=>s.range+=5.,1=>s.bounce+=1,2=>s.pierce+=1,3=>s.frost+=0.5,
            4=>s.range+=3.,5=>s.chain+=1,6=>{s.bounce+=1;s.crit+=0.05;},
            7=>s.pellets+=1,8=>{s.pierce+=1;s.frost+=0.48;},9=>s.pierce+=2,
            10=>s.pierce+=1,11=>{s.bounce+=1;s.crit+=0.03;},12=>s.frost+=0.35,13=>s.range+=6.,14=>s.frost+=0.33,15=>s.life+=0.20,_=>{}
        }}
        if matches!(id,5|8|10|11|12|14|17){s.cost*=0.75;}
        if id==15{s.cost*=0.80;}
        if id==16{s.range*=1.15;}
        s.range+=crate::melee126::grade_range126(id,rank.clamp(0,3));
        s
    }
}
// 0.10.1: additional 15% damage resistance, once after crit/synergy.
// Normalize the larger displayed boss health pool without turning it into
// a multi-minute sponge. Campaign bursts use the soft per-boss budget below.
const BOSS_RECEIVE10:f32=0.82;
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
    pub(super) fn weapon_stats_packet110(&self,id:i32,rank:i32)->PackedFloat32Array{if !(0..=crate::melee126::MAX_WEAPON126).contains(&id){return PackedFloat32Array::new();}let s=self.spec03(id,rank);PackedFloat32Array::from(&[s.damage,s.rate,s.speed,s.cost,s.mag as f32,s.reload,s.crit,s.range,s.pierce as f32,s.bounce as f32,s.chain as f32,s.frost,s.pellets as f32,s.life][..])}
    pub(super) fn reset_combat03(&mut self){
        self.slot=self.slot.min(1);if self.weapon[self.slot]<0{self.slot=0;}
        self.mag=std::array::from_fn(|i|if self.weapon[i]>=0{self.spec03(self.weapon[i],self.rarity[i]).mag}else{0});
        self.ammo=self.mag[self.slot];self.reload=0.;self.charge04=0.;self.combo=0;self.combo_time=0.;self.next_enemy_id=1;
        self.crates.clear();self.crate_broken=[0;36];self.hit_fx.clear();self.crit_fx=0.;self.reflect_fx=0.;self.reset_resources110();
    }
    pub(super) fn equip_weapon03(&mut self,slot:i32,id:i32,rarity:i32){
        if !self.weapon_allowed110(id){return;}
        self.cancel_melee128(false);
        let s=slot.clamp(0,1) as usize;self.weapon[s]=id;self.rarity[s]=crate::weapon129::actual_grade129(id,rarity);
        self.mag[s]=self.spec03(self.weapon[s],self.rarity[s]).mag;self.reset_ammo_slot110(s);
        if self.slot==s {self.ammo=self.mag[s];self.reload=0.;self.charge04=0.;self.fire_cd=self.fire_cd.max(0.13);}
    }
    fn weapon_snapshot124(&self,s:usize)->crate::weapon_swap124::WeaponSnapshot124{
        crate::weapon_swap124::WeaponSnapshot124{id:self.weapon[s],rank:self.rarity[s],mag:self.mag[s],reserve:self.reserve110[s],cap:self.reserve_cap110[s]}
    }
    fn held_weapons124(&self)->[crate::weapon_swap124::WeaponSnapshot124;2]{[self.weapon_snapshot124(0),self.weapon_snapshot124(1)]}
    fn fresh_weapon124(&self,id:i32,rank:i32)->crate::weapon_swap124::WeaponSnapshot124{
        let rank=crate::weapon129::actual_grade129(id,rank);crate::weapon_swap124::WeaponSnapshot124::fresh(id,rank,self.spec03(id,rank).mag)
    }
    pub(super) fn can_equip_reward124(&self,id:i32,rank:i32)->bool{
        !self.rush08.active()&&self.weapon_allowed110(id)&&crate::weapon_swap124::slot_for124(self.held_weapons124(),self.slot,self.fresh_weapon124(id,rank),false).is_some()
    }
    fn apply_weapon_snapshot124(&mut self,s:usize,w:crate::weapon_swap124::WeaponSnapshot124){
        if self.slot==s{self.cancel_melee128(false);}
        self.weapon[s]=w.id;self.rarity[s]=w.rank;self.mag[s]=w.mag;
        self.reserve110[s]=w.reserve;self.reserve_cap110[s]=w.cap;
        if self.slot==s{
            self.cancel_impulse115();self.guard114=0.;self.ammo=self.mag[s];self.reload=0.;self.charge04=0.;self.fire_cd=self.fire_cd.max(0.13);
        }
    }
    fn ground_point124(&self,origin:Vector2)->Vector2{
        // A visible floor spot just below the real merchandise/chest.
        // Choose a valid local candidate without lying inside collision art.
        let branch=self.world_branch_active124();
        for offset in [Vector2::new(0.,22.),Vector2::new(-22.,9.),Vector2::new(22.,9.),Vector2::new(0.,-23.),Vector2::ZERO]{
            let q=origin+offset;
            if self.valid(q,5.)&&!self.ground_weapons124.iter().any(|g|g.room==self.room&&g.branch==branch&&q.distance_to(Vector2::new(g.p[0],g.p[1]))<13.){
                return q;
            }
        }
        // No lost item if all displayed spots are occupied.
        self.p
    }
    fn leave_weapon124(&mut self,w:crate::weapon_swap124::WeaponSnapshot124,origin:Vector2){
        if w.id<0{return;}
        let q=self.ground_point124(origin);self.ground_token124=self.ground_token124.wrapping_add(1).max(1);
        self.ground_weapons124.push(crate::weapon_swap124::GroundWeapon124{token:self.ground_token124,room:self.room,branch:self.world_branch_active124(),p:[q.x,q.y],weapon:w});
    }
    pub(super) fn equip_reward_at124(&mut self,id:i32,rank:i32,origin:Vector2,allow_floor:bool)->bool{
        if self.rush08.active()||!self.weapon_allowed110(id){return false;}
        let incoming=self.fresh_weapon124(id,rank);
        let Some(s)=crate::weapon_swap124::slot_for124(self.held_weapons124(),self.slot,incoming,false)else{
            // A chest/risk reward remains a genuine item even when its ID
            // duplicates the other hand. Never turn it into a lost reward.
            if allow_floor{self.leave_weapon124(incoming,origin);self.dungeon_event=48;return true;}
            self.dungeon_event=47;return false;
        };
        let prior=self.weapon_snapshot124(s);
        if prior.id>=0{self.leave_weapon124(prior,origin);}
        self.apply_weapon_snapshot124(s,incoming);self.dungeon_event=1;true
    }
    pub(super) fn ground_weapon_data124_impl(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let branch=self.world_branch_active124();
        let mut v=Vec::new();
        for g in &self.ground_weapons124{
            if g.room==self.room&&g.branch==branch{
                let w=g.weapon;v.extend([g.p[0],g.p[1],w.id as f32,w.rank as f32,w.mag as f32,w.reserve as f32,w.cap as f32,g.token as f32]);
            }
        }
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn pick_ground_weapon124_impl(&mut self,token:i32)->bool{
        if self.rush08.active()||self.dead||self.win||!self.unlocked||self.corridor_dir>=0||token<=0{return false;}
        let branch=self.world_branch_active124();
        let Some(i)=self.ground_weapons124.iter().position(|g|g.token==token as u32&&g.room==self.room&&g.branch==branch)else{return false;};
        let g=self.ground_weapons124[i];let q=Vector2::new(g.p[0],g.p[1]);
        if self.p.distance_to(q)>30.||!self.drop_path123(self.p,q,&Self::obstacles(self.shape()))||!self.weapon_allowed110(g.weapon.id){return false;}
        let Some(s)=crate::weapon_swap124::slot_for124(self.held_weapons124(),self.slot,g.weapon,true)else{self.dungeon_event=47;return false;};
        let prior=self.weapon_snapshot124(s);
        // Consume this exact token once. Replacing it in-place with the old
        // item gives a new token so stale/replayed requests cannot cycle it.
        if prior.id>=0{
            self.ground_token124=self.ground_token124.wrapping_add(1).max(1);
            self.ground_weapons124[i]=crate::weapon_swap124::GroundWeapon124{token:self.ground_token124,weapon:prior,..g};
        }else{self.ground_weapons124.swap_remove(i);}
        self.apply_weapon_snapshot124(s,g.weapon);self.dungeon_event=1;true
    }
    pub(super) fn switch_weapon03(&mut self,slot:i32){
        if self.rush08.active(){return;}
        let n=slot.clamp(0,1)as usize;if n==self.slot||self.weapon[n]<0{return;}
        self.cancel_melee128(false);self.cancel_impulse115();self.guard114=0.;let previous=self.weapon[self.slot];self.switched110(previous,self.weapon[n]);self.slot=n;self.ammo=self.mag[n];self.reload=0.;self.charge04=0.;self.fire_cd=self.fire_cd.max(0.09);
    }
    pub(super) fn start_reload03(&mut self){
        let spec=self.active_spec03();
        if self.reload<=0.&&spec.mag>0&&self.mag[self.slot]<spec.mag&&self.reload_has_reserve110(){self.reload=spec.reload.max(0.16);}
    }
    pub(super) fn grant_relic03(&mut self)->i32{
        // Unique pickups, never waste a reward on a duplicate.
        let available:Vec<i32>=(0..18).filter(|&i| self.relic_allowed110(i)&&self.relic&(1u32<<i)==0).collect();
        if available.is_empty(){return -1;}
        let id=available[self.rng.range(available.len())];self.relic|=1u32<<id;
        if id==0 {self.max_hp+=2.;self.hp=(self.hp+2.).min(self.max_hp);}
        if id==9 {self.energy=(self.energy+24.).min(100.);}
        self.fx03(self.p,self.p,11,0.58,10.+id as f32);id
    }
    pub(super) fn fx03(&mut self,a:Vector2,b:Vector2,k:i32,life:f32,amount:f32){
        if self.hit_fx.len()>=160 {self.hit_fx.swap_remove(0);}
        let life=life.max(0.015);self.hit_fx.push(CombatFx03{a,b,k,life,max:life,amount});
    }
    fn combo_hit03(&mut self){ self.combo=(self.combo+1).min(99); self.combo_time=1.85; }
    fn roll_crit03(&mut self,chance:f32)->bool{self.rng.unit()<chance.clamp(0.,0.92)}
    pub(super) fn clear_segment03(a:Vector2,b:Vector2,obs:&[(f32,f32,f32,f32)])->bool{
        let d=b-a;let n=((d.length()/5.).ceil()as usize).max(1).min(112);
        for j in 1..n{let p=a+d*(j as f32/n as f32);if obs.iter().any(|&(x,y,w,h)|p.x>x&&p.x<x+w&&p.y>y&&p.y<y+h){return false;}}
        true
    }
    fn push_projectile03(&mut self,p:Vector2,dir:Vector2,id:i32,s:Spec03,damage:f32,force_crit:bool){
        if self.bullets.len()>=1000{return;}let v=dir.normalized_or_zero();if v.length()<0.01{return;}
        let crit=force_crit||self.roll_crit03(s.crit);
        self.bullets.push(Bullet{p,v:v*s.speed,life:s.life,damage,hostile:false,k:id,pierce:s.pierce,bounces:s.bounce,crit,last_target:0,hit_lock:0.,chain:s.chain,frost:s.frost,reflected:false,reflect_art1210:-1,hits:[0;12],hit_count:0,variant:0,motion112:ShotMotion112::default()});
    }
    pub(super) fn damage_enemy03(&mut self,idx:usize,base:f32,mut crit:bool,frost:f32,id:i32,origin:Vector2)->f32{
        if idx>=self.enemies.len()||self.enemies[idx].hp<=0. {return 0.;}
        if let Some(serial)=self.melee_combo128.capture{
            if !self.melee_combo128.record(serial,self.enemies[idx].z){return 0.;}
        }
        let at=self.enemies[idx].p;
        let chilled=self.enemies[idx].slow>0.025;
        // Chilled enemies become vulnerable to the hunting shard. Crystalline
        // shatter from the frost rod is an explicit damaging interaction.
        if chilled&&self.have03(REL_CRIT03)&&self.have03(REL_FROST03)&&!crit {crit=self.roll_crit03(0.14);}
        let mut damage=base.max(0.);
        if crit{damage*=if self.have03(REL_CRIT03){1.92}else{1.72};}
        if chilled&&self.have03(REL_FROST03)&&crit{damage*=1.18;}
        if id==8&&chilled&&crit{damage*=1.24;}
        // Single authoritative HP reduction point. Every weapon, ricochet,
        // chain, nova, reflection, hero skill and ultimate uses this method.
        // Apply once after all hero modifiers; ordinary enemies/crates remain exact.
        if self.enemies[idx].boss{damage*=BOSS_RECEIVE10;damage=self.boss_budget_damage110(self.enemies[idx],damage);}
        else{damage=self.absorb_elite_shield110(idx,damage,origin);}
        if damage<=0.{return 0.;}
        let f=if self.have03(REL_FROST03)&&crit{frost.max(0.9)}else{frost};
        let dealt=damage.min(self.enemies[idx].hp.max(0.));
        if self.audio1217.len()<1536 {
            let victim=self.enemies[idx];
            self.audio1217.extend([1.,id as f32,at.x,at.y,victim.k as f32,victim.boss as i32 as f32,dealt,(damage>=victim.hp)as i32 as f32]);
        }
        {
            let away=if at.distance_to(origin)>0.1{origin.direction_to(at)}else{self.p.direction_to(at)};
            let e=&mut self.enemies[idx];e.hp-=damage;
            if e.hp>0. && damage>(if e.boss{0.25}else{0.6}) && (e.boss||e.phase<7) {
                let strength=crate::melee126::melee_spec126(id).map(|s|s.push).unwrap_or_else(||match id{3=>10.,0|16|18|7=>7.,4|13=>5.,_=>4.});
                if e.boss {
                    // Visible but very small heavy-body recoil. A burst cannot
                    // repeatedly restart/accumulate an already active impulse.
                    let recoil=((2.5+strength*0.10)*(if crit{1.12}else{1.})).min(4.2);
                    if e.push114.length_squared()<=0.36{e.push114=away*recoil;}
                }else if miniboss_kind1214(e.k){
                    if e.wind<=0.&&e.motion<=0.&&e.push114.length_squared()<=0.36{e.push114=away*(strength*0.60).clamp(2.5,5.5);}
                }else{
                    // Raise all ordinary hit impulses proportionally; retain
                    // weapon weight, crit/elite resistance and combo modifiers.
                    e.push114=away*strength*1.20*(if crit{1.24}else{1.})*(if e.phase>0{0.56}else{1.});
                }
            }e.flash=e.flash.max(if crit{0.25}else{0.15});
            if f>0.{e.slow=e.slow.max(if e.boss{f*0.66}else{f});}
        }
        if dealt<=0. {return 0.;}
        let killed=self.enemies[idx].hp<=0.;let boss=self.enemies[idx].boss;
        let z=self.enemies[idx].z;self.tutorial_damage1214(z,dealt);let poisoned=killed&&self.poison_take110(z);
        // Thermal aftermath only for the existing nuclear-chaos attack's real HP hit.
        // This is a visual FX record, not another damage source or burning mechanic.
        if id==15&&!killed {
            if let Some(f)=self.hit_fx.iter_mut().find(|f|f.k==260&&f.amount==z as f32){f.a=at;f.b=at;f.life=1.;f.max=1.;}
            else{self.fx03(at,at,260,1.,z as f32);}
        }
        self.record_ultimate_damage07(dealt,killed,boss);
        self.combo_hit03();
        if crit {
            self.crit_fx=self.crit_fx.max(0.28);
            if (27..=50).contains(&id){self.fx03(self.hit_contact129.unwrap_or(at),origin,212+id-27,0.28,dealt);}else{self.fx03(at,origin,1,0.38,damage);}
            if self.have03(REL_BLOOD03){let gain=(dealt*0.055).min(0.30);self.hp=(self.hp+gain).min(self.max_hp);}
            if self.have03(REL_DASH03)&&self.have03(REL_CRIT03){self.dash_cd=(self.dash_cd-0.09).max(0.);}
        }else{if (27..=50).contains(&id){self.fx03(self.hit_contact129.unwrap_or(at),origin,212+id-27,0.21,dealt);}else{self.fx03(at,origin,0,0.18,damage);}}
        if f>0. {self.fx03(at,at,5,0.32,f);}
        if poisoned&&self.has_relic110(12)&&!self.build110.processing{self.poison_death110(idx,dealt);}
        dealt
    }
    fn direct_hit110(&mut self,idx:usize,base:f32,mut crit:bool,frost:f32,id:i32,origin:Vector2,obs:&[(f32,f32,f32,f32)])->f32{
        if idx>=self.enemies.len()||self.enemies[idx].hp<=0.{return 0.;}
        let chilled=self.enemies[idx].slow>0.025;let mut damage=base;
        let mut mirror:f32=0.;
        if id==18&&self.build110.mirror_charges>0{self.build110.mirror_charges-=1;mirror+=0.25;self.build110.effect(18);}
        if crate::melee126::is_melee126(id)&&self.build110.spark_left>0.{self.build110.spark_left=0.;mirror+=0.30;self.build110.effect(11);}
        damage*=1.+mirror.min(0.50f32);
        if self.build110.swap_left>0.&&self.build110.swap_target==id{self.build110.swap_left=0.;self.build110.swap_target=-1;damage*=1.20;self.build110.effect(17);}
        if self.build110.roll_crit>0.{self.build110.roll_crit=0.;if !crit{crit=self.roll_crit03(0.25);}self.build110.effect(13);}
        let dealt=self.damage_enemy03(idx,damage,crit,frost,id,origin);
        if dealt>0.{
            self.build110.last_direct_weapon=id;self.build110.last_direct_left=1.5;
            if self.has_relic110(14){self.build110.combo_hits+=1;if self.build110.combo_hits%8==0{self.energy=(self.energy+5.).min(100.);self.build110.effect(14);}}
            if chilled&&(id==17||self.has_relic110(10))&&self.build110.frost_cd<=0.{
                let mut chained=false;
                let count=if id==17{2}else{1};let mut at=self.enemies[idx].p;
                let mut seen=vec![self.enemies[idx].z];
                for hop in 0..count{
                    let mut nearest=None;let mut distance=92.;
                    for (i,e) in self.enemies.iter().enumerate(){if e.hp<=0.||seen.contains(&e.z)||self.melee_combo128.captured(e.z){continue;}let dist=e.p.distance_to(at);if dist<distance&&Self::clear_segment03(at,e.p,obs){distance=dist;nearest=Some(i);}}
                    let Some(i)=nearest else{break;};let dest=self.enemies[i].p;seen.push(self.enemies[i].z);
                    let amount=damage*if id==17{if hop==0{0.55}else{0.40}}else{0.35};
                    self.fx03(at,dest,4,0.24,amount);if self.damage_enemy03(i,amount,false,0.40,17,at)>0.{chained=true;}at=dest;
                }
                if chained{self.build110.frost_cd=if id==17{0.45}else{0.55};self.build110.effect(if id==17{17}else{10});}
            }
        }
        dealt
    }
    fn poison_cloud110(&mut self,at:Vector2,exclude:u32,obs:&[(f32,f32,f32,f32)]){
        self.fx03(at,at,16,0.38,30.);self.build110.effect(19);
        for i in 0..self.enemies.len(){let e=self.enemies[i];if e.hp>0.&&e.z!=exclude&&e.p.distance_to(at)<=30.&&Self::clear_segment03(at,e.p,obs){self.mark_poison110(i,at);self.enemies[i].slow=self.enemies[i].slow.max(0.55);}}
    }
    fn poison_death110(&mut self,idx:usize,dealt:f32){
        self.build110.processing=true;let at=self.enemies[idx].p;let id=self.enemies[idx].z;
        self.fx03(at,at,16,0.42,45.);self.build110.effect(12);
        let obs=Self::obstacles(self.shape());let amount=(dealt*0.30).clamp(0.1,6.);
        for i in 0..self.enemies.len(){let e=self.enemies[i];if e.hp>0.&&e.z!=id&&e.p.distance_to(at)<45.&&Self::clear_segment03(at,e.p,&obs){self.damage_enemy03(i,amount,false,0.,19,at);}}
        self.build110.processing=false;
    }
    pub(super) fn poison_tick110(&mut self,d:f32){
        let mut due=Vec::new();
        for mark in &mut self.build110.poison{mark.remaining=(mark.remaining-d).max(0.);mark.tick-=d;if mark.tick<=0.&&mark.remaining>0.{mark.tick+=0.4;due.push((mark.z,mark.origin));}}
        for (z,origin) in due{if let Some(idx)=self.enemies.iter().position(|e|e.z==z&&e.hp>0.){self.damage_enemy03(idx,0.55,false,0.,19,origin);}}
        let alive:Vec<u32>=self.enemies.iter().filter(|e|e.hp>0.).map(|e|e.z).collect();
        self.build110.poison.retain(|p|p.remaining>0.&&alive.contains(&p.z));
    }
    fn chain03(&mut self,origin_index:usize,base:f32,count:u8,obs:&[(f32,f32,f32,f32)]){
        if count==0||origin_index>=self.enemies.len(){return;}
        let mut at=self.enemies[origin_index].p;let mut seen=[0u32;12];seen[0]=self.enemies[origin_index].z;let mut used=1usize;
        let mut dmg=base*0.67;
        for _ in 0..count.min(8){
            let mut next=None;let mut best=if self.have03(REL_LINK03){110.}else{90.};
            for (i,e) in self.enemies.iter().enumerate(){if e.hp<=0.||seen[..used].contains(&e.z)||self.melee_combo128.captured(e.z){continue;}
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
        self.crates.clear();self.hit_fx.clear();self.charge04=0.;
        if self.rush08.active()&&self.room==crate::rush_bridge09::RUSH_PREP09{return;}
        let kind=self.rooms[self.room].unwrap().kind;
        let key=(self.seed as u64)^((self.floor as u64+1)<<54)^((self.room as u64+3)*129_187);
        // Keep entry, merchant and interaction lanes completely clear.
        let count=match kind{1=>3+(Self::seed_crate03(key)%4) as u8,4=>2,5|2|6=>2,0=>1,_=>0};
        let count=self.cover_count110(count);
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
        if let Some(serial)=self.melee_combo128.capture{
            if !self.melee_combo128.record(serial,u32::MAX-self.crates[i].id as u32){return;}
        }
        let c=self.crates[i];self.crates[i].hp-=damage;
        if self.crates[i].hp>0.{self.fx03(c.p,origin,0,0.12,damage);return;}
        self.crate_broken[self.room]|=1u64<<c.id;self.fx03(c.p,origin,6,0.62,damage);
        match c.k{
            0=>{self.push_drop129(c.p,0);if self.rng.range(3)==0{self.push_drop129(c.p+Vector2::new(6.,-5.),0);}},
            1=>{self.push_drop129(c.p,1);let heart_roll=self.rng.range(12)==0;if heart_roll&&!self.rooms[self.room].is_some_and(|r|r.kind==4){self.push_drop129(c.p+Vector2::new(5.,3.),2);}},
            _=>{self.push_drop129(c.p,0);self.push_drop129(c.p+Vector2::new(-6.,3.),1);
                let r=self.rng.range(16);
                if r==0{self.push_drop129(c.p+Vector2::new(6.,2.),4);}
                else if r<=4{self.push_drop129(c.p+Vector2::new(6.,2.),3);}
            }
        }
    }
    fn swing03(&mut self,dir:Vector2,len:f32,damage:f32,all:bool,skill_reflect:bool,crit_chance:f32,frost:f32,id:i32,force_crit:bool){
        let at=self.p;let facing=dir.normalized_or_zero();let obs=Self::obstacles(self.shape());let extent=len;
        let boss_extra=self.boss_radius04()-6.;let cone=if id==13||id==18{-0.05}else{0.20};
        if id==13 {self.fx03(at,at+facing*len,15,0.27,len);}else if all {self.fx03(at,at,10,0.32,len);} else {self.fx03(at,at+facing*len,2,0.19,len);}
        let mut hits=0;
        for i in 0..self.enemies.len(){
            let e=self.enemies[i];if e.hp<=0.{continue;}let v=e.p-at;
            if v.length()>extent+if e.boss{boss_extra}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)-6.}else{0.}||(!all&&v.normalized_or_zero().dot(facing)<cone)||!Self::clear_segment03(at,e.p,&obs){continue;}
            let crit=force_crit||self.roll_crit03(crit_chance);let dealt=if self.build110.normal_melee{self.direct_hit110(i,damage,crit,frost,id,at,&obs)}else{self.damage_enemy03(i,damage,crit,frost,id,at)};if dealt>0.{hits+=1;}
            if crit&&self.have03(REL_LINK03){self.chain03(i,damage,1,&obs);}
        }
        for i in 0..self.crates.len(){let c=self.crates[i];let v=c.p-at;
            if c.hp>0.&&v.length()<extent+8.&&(all||v.normalized_or_zero().dot(facing)>cone)&&Self::clear_segment03(at,c.p,&obs){self.hit_crate03(i,damage,at);}}
        // Hero skill guard preserves its existing authored parry behaviour.
        self.guard114=match id {4=>0.095,3|13=>0.155,_=>0.13};
        self.guard_dir114=facing;self.guard_len114=len;self.guard_cone114=if all{-1.01}else{cone};
        self.guard_id114=id;self.guard_reflect1210=skill_reflect;self.guard_paid114=false;
        if hits>0&&id==3 {self.skill_fx=self.skill_fx.max(0.20);}
    }
    // Three accepted strikes, actual native directional contact and lunge.
    // Animation only observes this result. Damage is not timed to the renderer
    // and may occur once to each target in this accepted action's ledger.
    fn combo_swing128(&mut self,dir:Vector2,s:Spec03,id:i32,rank:i32){
        let Some(m)=crate::melee128::profile128(id,self.melee_combo128.stage(id),s.range) else{return;};
        let duration=(s.rate*m.cadence).max(0.10);
        let facing=dir.rotated(m.aim_offset).normalized_or_zero();
        self.fire_cd=duration;
        self.start_impulse115(dir,m.lunge,m.impulse_time.min(duration*0.9),0.42);
        let at=self.p;
        let action=self.melee_combo128.accept(id,duration,[facing.x,facing.y],[at.x,at.y]);let serial=action.serial;
        debug_assert_eq!(m.stage,action.stage);self.tutorial_combo1214(action.stage);
        let obs=Self::obstacles(self.shape());let range=m.range;let cone=m.cone();
        let ct=|p:Vector2,r:f32|->Option<f32>{
            let (q,t)=crate::melee126::strike_contact126([at.x,at.y],[facing.x,facing.y],[p.x,p.y],r,range,cone)?;
            if obs.iter().any(|&(x,y,w,h)|hitbox119::rect_t([at.x,at.y],q,[x,y],[x+w,y+h]).is_some()){return None;}
            Some(t)
        };
        let mut contacts:Vec<(bool,usize,f32)>=self.enemies.iter().enumerate().filter_map(|(i,e)|{
            if e.hp<=0.{return None;}
            let radius=if e.boss{(self.boss_radius04()-6.).max(10.)}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)}else{7.};
            ct(e.p,radius).map(|d|(false,i,d))
        }).collect();
        contacts.extend(self.crates.iter().enumerate().filter_map(|(i,c)|{
            if c.hp<=0.{return None;}ct(c.p,8.).map(|d|(true,i,d))
        }));
        // Narrow attacks process cover & monsters in real contact order. All
        // sweeps process one ellipse/circle against one enemy, never per frame.
        contacts.sort_by(|a,b|a.2.total_cmp(&b.2).then_with(||b.0.cmp(&a.0)));
        let mut hit_no=0usize;let mut crate_no=0usize;
        self.build110.normal_melee=true;
        for (is_crate,i,dist) in contacts{
            if is_crate {
                if crate_no>=m.cap||(m.narrow&&hit_no>=m.cap){continue;}
                let amount=s.damage*m.amount(dist,range,if m.narrow{hit_no}else{0});
                self.hit_crate03(i,amount,at);crate_no+=1;
                // Thrust can pierce only if the real cover is destroyed.
                if m.narrow&&(m.cap==1||self.crates[i].hp>0.){break;}
                continue;
            }
            if hit_no>=m.cap{if m.narrow{break;}continue;}
            if self.enemies[i].hp<=0.||self.melee_combo128.seen(serial,self.enemies[i].z){continue;}
            let amount=s.damage*m.amount(dist,range,hit_no);hit_no+=1;
            let crit=self.roll_crit03(s.crit);
            let dealt=self.direct_hit110(i,amount,crit,s.frost+m.extra_slow,id,at,&obs);
            if dealt>0.{
                let e=&mut self.enemies[i];
                if !e.boss&&e.hp>0.&&!miniboss_kind1214(e.k){
                    if id==38{let p=e.p;e.push114=Vector2::ZERO;
                        let force=[5.,9.,13.][m.stage as usize];
                        let toward=p.direction_to(at)*p.distance_to(at).min(force);
                        let q=self.move_at(p,toward,8.);self.enemies[i].p=q;
                    }else{e.push114*=m.push_scale;}
                }
                if crit&&self.have03(REL_LINK03){self.chain03(i,amount,1,&obs);}
            }
        }
        self.build110.normal_melee=false;
        self.melee_combo128.capture=None;
        // Only the accepted third strike invokes existing grade-specific
        // edge/shard mechanics. The shared ledger also excludes every
        // primary target and all sibling-wave contacts, so no double damage.
        if m.stage==2&&((matches!(id,0|16)&&rank>=2)||(id==4&&rank==3)||id==13){
            let mut edge=s;edge.speed=360.;edge.life=0.46;
            edge.pierce=if matches!(id,0|16){2}else if id==13&&rank>=2{1}else{0};
            edge.bounce=0;edge.chain=0;
            let number=if id==13{if rank>=2{3}else{2}}else{1};
            let variant=match id{0=>75,16=>76,4=>77,_=>78};
            let amount=s.damage*m.damage*if id==13{0.47}else{0.73};
            for q in 0..number{
                let v=dir.rotated((q as f32-(number-1)as f32*0.5)*0.16);
                let before=self.bullets.len();
                self.push_projectile03(self.p+v*(if id==13{15.}else{12.}),v,id,edge,amount,id!=13);
                if self.bullets.len()>before {
                    let b=&mut self.bullets[before];b.variant=variant;
                    // Friendly combo tags reserve the otherwise unused owner
                    // field for attack serial. Hostile owner/phrase is untouched.
                    b.motion112.owner=serial;
                }
            }
        }
        self.guard114=m.guard_time.min(duration*0.64);
        self.guard_dir114=facing;self.guard_len114=m.guard_range;self.guard_cone114=m.guard_cone();
        // Capture the actual equipped instance grade when this strike starts.
        self.guard_id114=id;self.guard_reflect1210=rank>=2;self.guard_paid114=false;
        self.fx03(at,at+facing*range,m.code,duration,range);
        self.skill_fx=self.skill_fx.max(if matches!(id,3|23|25)&&m.stage==2{0.25}else{0.15});
    }
    pub(super) fn player_attack03(&mut self,aim:Vector2,fire:bool,skill:bool,d:f32){
        let fire=fire&&!self.ultimate_active07();let skill=skill&&!self.ultimate_active07();
        let mut dir=aim.normalized_or_zero();if dir.length()<0.01{dir=Vector2::RIGHT;}
        self.combo_time=(self.combo_time-d).max(0.);if self.combo_time<=0.{self.combo=0;}
        self.crit_fx=(self.crit_fx-d).max(0.);self.reflect_fx=(self.reflect_fx-d).max(0.);
        for fx in &mut self.hit_fx {fx.life-=d;}self.hit_fx.retain(|fx|fx.life>0.);
        // Ordinary rooms preserve their original slow mana regeneration.
        // Live boss arenas use finite physical crystals FIRST, then a slow
        // automatic fallback only once the quota and current drops are gone.
        let power=self.have03(REL_POWER03);
        let mut regen:f32=if power{4.15}else{1.65};
        if !self.unlocked&&self.rooms[self.room].is_some_and(|r|r.kind==4){
            if let Some(b)=self.enemies.iter().find(|e|e.boss&&e.hp>0.){
                let mana_present=self.drops.iter().any(|d|d.k==1);
                regen=if self.boss_supply118.z==b.z{self.boss_supply118.arena_mana_rate120(mana_present,power)}else{0.};
            }else{regen=0.;}
        }
        self.energy=(self.energy+d*regen).min(100.);
        if self.reload>0.{self.reload=(self.reload-d).max(0.);if self.reload<=0.{self.finish_reload110();}}
        self.ammo=self.mag[self.slot].max(0);
        let id=self.weapon[self.slot].clamp(0,crate::melee126::MAX_WEAPON126);let rank=self.rarity[self.slot].clamp(0,3);let s=self.active_spec03();
        if id==15 {self.charge_star04(dir,fire,d,s,rank);}else if crate::weapon129::charge129(id)>0.{self.charge_ranged129(dir,fire,d,s,id,rank);}else if fire&&self.fire_cd<=0.&&self.reload<=0.&&(!crate::melee126::is_melee126(id)||self.dash_time<=0.) {
            if s.mag>0&&self.mag[self.slot]<=0{self.start_reload03();}
            else if self.energy+0.001>=s.cost{
                self.attack_serial113+=1;self.fire_cd=s.rate;if self.audio1217.len()<1536 {self.audio1217.extend([0.,id as f32,0.,self.p.x,self.p.y,0.,0.,0.]);}self.energy=(self.energy-s.cost).max(0.);
                let last_bonus=if matches!(self.ammo_mode110(self.slot),2|3)&&s.mag>0&&self.mag[self.slot]==1&&self.has_relic110(16){self.build110.effect(16);1.30}else{1.};
                let phase_charge=id==20&&self.build110.roll_shot>0.;if phase_charge{self.build110.roll_shot=0.;self.build110.effect(20);}
                if s.mag>0{self.mag[self.slot]-=1;self.ammo=self.mag[self.slot];}
                if crate::melee126::is_melee126(id){
                    self.combo_swing128(dir,s,id,rank);
                }else if id>=27{
                    self.fire_ranged129(dir,s,id,1.,false,last_bonus);
                } else {
                    let muzzle=match id{9=>7,10=>12,11=>13,12=>14,14=>16,_=>8};
                    self.fx03(self.p+dir*7.,self.p+dir*20.,muzzle,if id==9{0.18}else{0.12},id as f32);
                    for i in 0..s.pellets{
                        let angle=match id{7=>(i as f32-(s.pellets-1)as f32*0.5)*0.115,10=>(i as f32-1.)*0.135,11=>(i as f32-0.5)*0.19,12=>(i as f32-1.)*0.26,_=>0.};
                        let a=dir.rotated(angle);let mut shot=s;let mut damage=s.damage*last_bonus;let mut spawn=self.p+a*10.;
                        if phase_charge{shot.pierce=2;shot.crit=(shot.crit+0.20).min(0.92);damage*=1.20;}
                        if id==10&&i!=1{damage*=0.80;}
                        if id==11{spawn+=Vector2::new(-dir.y,dir.x)*(if i==0{-5.5}else{5.5});}
                        if id==12{if i==1{shot.pierce=1;}else{damage*=0.84;shot.speed*=0.86;}}
                        
                        // The two central legendary scattergun pellets can
                        // travel through one additional enemy.
                        if id==7&&rank==3&&(i==s.pellets/2||i+1==s.pellets/2){shot.pierce=1;}
                        let before=self.bullets.len();self.push_projectile03(spawn,a,id,shot,damage,false);
                        if self.bullets.len()>before{
                            self.bullets[before].variant=if id==14{20+rank as u8}else if id==19{90}else if phase_charge{91}else{80};
                        }
                    }
                }
                if !crate::melee126::is_melee126(id){
                    let (distance,duration,initial)=recoil_spec122(id,rank,1.);
                    self.start_impulse115(-dir,distance,duration,initial);
                }
                if s.mag>0&&self.mag[self.slot]<=0{self.start_reload03();}
            }else{self.fire_cd=0.09;}
        }
        if skill&&self.skill_cd<=0. {
            self.melee_combo128.reset_sequence();
            self.skill_cd=(match self.hero{0=>5.4,1=>5.8,2=>6.7,3=>7.2,_=>5.0})*(if self.have03(REL_CLOCK03){0.85}else{1.});
            self.skill_fx=0.50;
            let dmg_scale=[1.,1.09,1.20,1.35][rank as usize];
            match self.hero{
                0=>{
                    self.swing03(dir,77.,7.1*dmg_scale,false,true,0.23,0.,0,false);
                    let mut edge=Spec03::weapon(2,0);edge.speed=415.;edge.life=0.70;edge.pierce=3;edge.chain=0;edge.frost=0.;
                    let before=self.bullets.len();self.push_projectile03(self.p+dir*13.,dir,0,edge,8.0*dmg_scale,false);if self.bullets.len()>before{self.bullets[before].variant=72;}
                    self.fx03(self.p,self.p+dir*82.,9,0.35,8.0*dmg_scale);
                },
                1=>{
                    let mut bolt=Spec03::weapon(2,0);bolt.speed=500.;bolt.life=1.2;bolt.pierce=1;
                    for i in 0..7{let v=dir.rotated((i as f32-3.)*0.085);let before=self.bullets.len();self.push_projectile03(self.p+v*9.,v,2,bolt,3.8*dmg_scale,true);if self.bullets.len()>before{self.bullets[before].variant=73;}}
                    self.crit_fx=0.38;self.fx03(self.p,self.p+dir*55.,9,0.27,7.);
                },
                2=>{
                    let at=self.p;let dur=if self.have03(REL_FROST03){3.6}else{2.6};let obs=Self::obstacles(self.shape());
                    self.fx03(at,at,5,0.65,103.);
                    for i in 0..self.enemies.len(){let e=self.enemies[i];if e.hp>0.&&e.p.distance_to(at)<103.&&Self::clear_segment03(at,e.p,&obs){self.damage_enemy03(i,4.7*dmg_scale,false,dur,8,at);}}
                    for b in &mut self.bullets{if b.hostile&&b.p.distance_to(at)<110.{b.v*=0.38;b.life=b.life.min(2.8);b.motion112.accel=0.;}}
                },
                3=>{
                    self.armor=3.;self.inv=self.inv.max(0.46);self.swing03(dir,86.,10.5*dmg_scale,true,true,0.14,0.90,3,false);
                },
                _=>{
                    self.dash_time=0.26;self.dash_skill09=true;self.inv=self.inv.max(0.4);self.dash_v=dir;
                    self.swing03(dir,92.,7.8*dmg_scale,false,true,0.30,0.,4,false);
                    let mut shade=Spec03::weapon(2,0);shade.speed=435.;shade.life=0.34;shade.pierce=2;
                    let before=self.bullets.len();self.push_projectile03(self.p+dir*11.,dir,4,shade,5.4*dmg_scale,true);if self.bullets.len()>before{self.bullets[before].variant=74;}
                    self.fx03(self.p,self.p+dir*96.,9,0.40,9.);
                }
            }
        }
        self.crates.retain(|c|c.hp>0.);
    }
    // The later mythos sprites have larger central bodies. Only the core
    // receives damage, never the outer scenery/tentacle silhouette.
    pub(super) fn boss_radius04(&self)->f32{
        let biome=self.order.get(self.floor.max(0) as usize).copied().unwrap_or(0);
        (match biome {4=>64.,6=>66.,8|9=>68.,_=>40.})*(2./3.)
    }
    // Real accepted attacks for the larger fantasy arsenal. All shots still
    // use the authoritative swept projectile collision and ordinary damage.
    fn fire_ranged129(&mut self,dir:Vector2,s:Spec03,id:i32,power:f32,charged:bool,last_bonus:f32){
        let power=power.clamp(0.0,1.0);let strength=if charged{0.47+0.53*power}else{1.};
        self.fx03(self.p+dir*7.,self.p+dir*20.,crate::weapon129::muzzle_code129(id),if charged{0.24}else{0.15},power);
        for i in 0..s.pellets{
            let angle=crate::weapon129::fan_angle129(id,i,s.pellets);
            let a=dir.rotated(angle);let mut shot=s;let mut spawn=self.p+a*10.;
            if id==33{spawn+=Vector2::new(-dir.y,dir.x)*(if i<s.pellets/2{-3.}else{3.});}
            if charged{
                shot.speed*=0.80+0.20*power;
                if power<0.7{shot.pierce=shot.pierce.saturating_sub(1);}
                if id==28&&power>=0.95{shot.pierce=shot.pierce.saturating_add(1);}
                if id==50&&power>=0.95&&i==s.pellets/2{shot.chain=shot.chain.saturating_add(1);}
            }
            let mut dmg=s.damage*strength*last_bonus;
            if id==34&&i!=1{dmg*=0.86;}
            let before=self.bullets.len();
            self.push_projectile03(spawn,a,id,shot,dmg,false);
            if self.bullets.len()>before{self.bullets[before].variant=if charged{92}else{80};}
        }
    }
    pub(super) fn charge_duration129_impl(&self,id:i32,rank:i32)->f32{
        if id==15{return self.charge_duration04(rank);}
        let total=crate::weapon129::charge129(id);
        if total<=0.{return 0.;}
        total*[1.,0.97,0.93,0.89][rank.clamp(0,3)as usize]*if self.have03(REL_CLOCK03){0.9}else{1.}
    }
    fn charge_ranged129(&mut self,aim:Vector2,fire:bool,d:f32,s:Spec03,id:i32,rank:i32){
        let dur=self.charge_duration129_impl(id,rank);
        if self.fire_cd>0.||self.reload>0.{self.charge04=0.;return;}
        if self.mag[self.slot]<=0{self.charge04=0.;if fire{self.start_reload03();}return;}
        let old=self.charge04;
        if fire{
            if old<=0.&&s.cost>0.&&self.energy+0.001<s.cost*0.796{return;}
            self.charge04=(old+d).min(dur);
            let f=crate::weapon129::charged_power129(self.charge04,dur);
            if (old*12.).floor()!=(self.charge04*12.).floor()||old==0.{
                let p=self.p+aim*14.;self.fx03(p,p,crate::weapon129::charge_code129(id),0.16,f);
            }
            // Automatic release at precisely the cap prevents holding longer
            // from increasing damage, firing a duplicate, or going unbounded.
            if self.charge04+0.00001>=dur{self.release_ranged129(aim,s,id,rank,1.);}
        }else if old>0.{
            let f=crate::weapon129::charged_power129(old,dur);self.charge04=0.;
            if f>=0.40{self.release_ranged129(aim,s,id,rank,f);}
        }
    }
    fn release_ranged129(&mut self,aim:Vector2,s:Spec03,id:i32,rank:i32,requested:f32){
        self.charge04=0.;
        if self.mag[self.slot]<=0||self.reload>0.||self.fire_cd>0.{return;}
        let available=if s.cost>0.{((self.energy/s.cost-0.66)/0.34).clamp(0.,1.)}else{1.};
        let power=requested.clamp(0.,1.).min(available);
        if power<0.40{return;}
        let cost=s.cost*(0.66+0.34*power);
        if self.energy+0.001<cost{return;}
        self.energy=(self.energy-cost).max(0.);
        self.attack_serial113+=1;self.fire_cd=s.rate;if self.audio1217.len()<1536 {self.audio1217.extend([0.,id as f32,power,self.p.x,self.p.y,0.,0.,0.]);}
        self.mag[self.slot]-=1;self.ammo=self.mag[self.slot];
        let last=if matches!(self.ammo_mode110(self.slot),2|3)&&self.mag[self.slot]==0&&self.has_relic110(16){self.build110.effect(16);1.30}else{1.};
        self.fire_ranged129(aim,s,id,power,true,last);self.tutorial_charge1214(power);
        let (distance,duration,initial)=recoil_spec122(id,rank,power);self.start_impulse115(-aim,distance,duration,initial);
        self.skill_fx=self.skill_fx.max(0.18+0.14*power);
        if self.mag[self.slot]<=0{self.start_reload03();}
    }
    fn steer_ranged129(&self,b:&mut Bullet,d:f32){
        if b.hostile||b.reflected||b.life<=0.||b.variant==93{return;}
        let want=match b.k{
            // The boomerang turns home along actual continuous flight;
            // it cannot teleport, penetrate a wall or award extra ammo.
            37=>{
                if b.life>0.90{b.v=b.v.rotated(0.78*d);return;}
                if b.p.distance_to(self.p)<11.{b.life=0.;return;}
                Some((b.p.direction_to(self.p),7.4))
            },
            39|43=>{
                let hit_n=b.hit_count.min(12)as usize;
                let obs=Self::obstacles(self.shape());let limit=if b.k==39{176.}else{220.};
                self.enemies.iter().filter(|e|e.hp>0.&&!b.hits[..hit_n].contains(&e.z)&&e.p.distance_to(b.p)<=limit&&Self::clear_segment03(b.p,e.p,&obs))
                    .min_by(|x,y|x.p.distance_squared_to(b.p).total_cmp(&y.p.distance_squared_to(b.p)))
                    .map(|e|(b.p.direction_to(e.p),if b.k==39{3.6}else{2.1}))
            },
            _=>None,
        };
        if let Some((dir,turn))=want{
            let diff=(dir.angle()-b.v.angle()+std::f32::consts::PI).rem_euclid(std::f32::consts::TAU)-std::f32::consts::PI;
            b.v=b.v.rotated(diff.clamp(-turn*d,turn*d));
        }
    }
    fn special_impact129(&mut self,b:&mut Bullet,at:Vector2,primary:Option<u32>,obs:&[(f32,f32,f32,f32)])->bool{
        if b.hostile||b.reflected||b.variant==93{return false;}
        let (radius,scale)=match b.k{36=>(31.,0.47),41=>(42.,0.30),45=>(34.,0.38),47=>(30.,0.27),_=>return false};
        self.fx03(at,at,crate::weapon129::impact_code129(b.k),0.30,radius);
        let z=primary.unwrap_or(0);
        let hit_n=b.hit_count.min(12)as usize;
        for i in 0..self.enemies.len(){
            let e=self.enemies[i];
            if e.hp<=0.||e.z==z||b.hits[..hit_n].contains(&e.z)||e.p.distance_to(at)>radius||!Self::clear_segment03(at,e.p,obs){continue;}
            let dealt=self.damage_enemy03(i,b.damage*scale,false,b.frost,b.k,at);
            if dealt>0.&&b.k==41&&!self.enemies[i].boss&&self.enemies[i].hp>0.{
                let p=self.enemies[i].p;let push=p.direction_to(at)*p.distance_to(at).min(12.);
                let q=self.move_at(p,push,8.);self.enemies[i].p=q;
            }
        }
        // Star-rift ends in several real short fragments. Seed their hit
        // lists with the parent impact identity so it cannot strike twice.
        if b.k==47{
            let mut shot=Spec03::weapon(47,0);shot.speed=235.;shot.life=0.36;shot.pierce=0;shot.bounce=0;shot.chain=0;
            let dmg=b.damage*0.28;
            for k in 0..6{
                let ang=b.v.angle()+k as f32*std::f32::consts::TAU/6.;let v=Vector2::new(ang.cos(),ang.sin());
                // At a solid impact face, do not spawn fragments inside stone.
                let q=at+v*5.;if !self.valid(q,2.){continue;}
                let before=self.bullets.len();self.push_projectile03(q,v,47,shot,dmg,false);
                if self.bullets.len()>before{let child=&mut self.bullets[before];child.variant=93;child.hits=b.hits;child.hit_count=b.hit_count;}
            }
        }
        b.life=0.;true
    }
    fn charge_duration04(&self,rank:i32)->f32{
        let base=0.58-(rank.clamp(0,3) as f32)*0.035;
        if self.have03(REL_CLOCK03){base*0.90}else{base}
    }
    fn charge_star04(&mut self,aim:Vector2,fire:bool,d:f32,s:Spec03,rank:i32){
        let dur=self.charge_duration04(rank);
        if self.fire_cd>0.||self.reload>0.{self.charge04=0.;return;}
        let old=self.charge04;
        if fire{
            if old<=0.&&self.energy<s.cost*0.76{return;}
            self.charge04=(old+d).min(dur);
            let f=(self.charge04/dur).clamp(0.,1.);
            if (old*24.).floor()!=(self.charge04*24.).floor()||old==0.{
                let p=self.p+aim*14.;self.fx03(p,p,17,0.19,f);
            }
            if self.charge04+0.00001>=dur{
                self.fire_charged_star04(aim,s,rank,1.);
            }
        }else if old>0.{
            let f=(old/dur).clamp(0.,1.);self.charge04=0.;
            // A deliberate early release below the usable phase cancels,
            // not a free attack; the cost is paid only for a launched star.
            if f>=0.44{self.fire_charged_star04(aim,s,rank,f);}
        }
    }
    fn fire_charged_star04(&mut self,aim:Vector2,s:Spec03,rank:i32,requested:f32){
        self.charge04=0.;
        let available=((self.energy/s.cost.max(0.01)-0.58)/0.42).clamp(0.,1.);
        let power=requested.min(available);if power<0.44{return;}
        let cost=s.cost*(0.58+0.42*power);let damage=s.damage*(0.45+0.55*power);
        self.energy=(self.energy-cost).max(0.);self.attack_serial113+=1;self.fire_cd=s.rate;if self.audio1217.len()<1536 {self.audio1217.extend([0.,15.,power,self.p.x,self.p.y,0.,0.,0.]);}
        self.fx03(self.p+aim*10.,self.p+aim*23.,17,0.36,power);
        let mut shot=s;shot.speed*=0.80+0.20*power;
        let before=self.bullets.len();self.push_projectile03(self.p+aim*13.,aim,15,shot,damage,false);
        if self.bullets.len()>before{self.bullets[before].variant=10+rank.clamp(0,3)as u8;}
        let (distance,duration,initial)=recoil_spec122(15,rank,power);
        self.start_impulse115(-aim,distance,duration,initial);
        self.skill_fx=self.skill_fx.max(0.22+power*0.13);
    }
    fn push_tide_enemy04(&mut self,i:usize,direction:Vector2,amount:f32){
        if i>=self.enemies.len()||self.enemies[i].boss||miniboss_kind1214(self.enemies[i].k)||self.enemies[i].hp<=0.{return;}
        let p=self.enemies[i].p;let push=direction.normalized_or_zero()*((5.8+amount*0.63).min(10.5)*1.20);
        let to=self.move_at(p,push,8.);self.enemies[i].p=to;
        if p.distance_to(to)>0.25{self.fx03(p,to,12,0.20,p.distance_to(to));}
    }
    fn fragment04(&mut self,at:Vector2,dir:Vector2,id:i32,damage:f32,frost:f32,variant:u8,hits:[u32;12],used:u8){
        if self.bullets.len()>=1000{return;}let v=dir.normalized_or_zero();if v.length()<0.01{return;}
        let speed=if id==14{205.}else{278.};
        self.bullets.push(Bullet{p:at+v*3.,v:v*speed,life:if id==14{0.47}else{0.39},damage,hostile:false,k:id,pierce:0,bounces:0,crit:false,last_target:0,hit_lock:0.,chain:0,frost,reflected:false,reflect_art1210:-1,hits,hit_count:used.min(12),variant,motion112:ShotMotion112::default()});
    }
    fn acid_split04(&mut self,b:Bullet,at:Vector2,direction:Vector2,exclude:u32){
        let rank=b.variant.saturating_sub(20).min(3);
        let mut seen=[0u32;12];let mut used=0;if exclude!=0{seen[0]=exclude;used=1;}
        self.fx03(at,at,16,0.43,18.+rank as f32*3.5);
        let n=if rank>=3{4}else{3};
        let damage=b.damage*if rank>=2{0.46}else{0.40};
        let slow=b.frost*0.70;
        for i in 0..n{let a=direction.normalized_or_zero().rotated((i as f32-(n-1)as f32*0.5)*0.50);
            self.fragment04(at,a,14,damage,slow,1,seen,used);
        }
    }
    fn burst_star04(&mut self,b:Bullet,at:Vector2,exclude:u32,obs:&[(f32,f32,f32,f32)]){
        let rank=b.variant.saturating_sub(10).min(3);
        let full=Spec03::weapon(15,rank as i32).damage.max(0.01);
        let quality=(b.damage/full).clamp(0.42,1.);
        let radius=(45.+7.*rank as f32)*(0.72+0.28*quality);
        let damage=b.damage*(0.52+rank as f32*0.035);
        self.fx03(at,at,17,0.52,radius);
        let boss=self.boss_radius04()*0.43;
        // The direct target receives its direct hit, not the nova hidden on
        // top of it. Further targets each take the nova exactly once;
        // short shrapnel can then travel outside this burned region.
        let mut seen=[0u32;12];let mut used=0usize;let mut over=false;
        if exclude!=0{seen[used]=exclude;used+=1;}
        for i in 0..self.enemies.len(){
            let e=self.enemies[i];if e.hp<=0.||e.z==exclude{continue;}
            if e.p.distance_to(at)<=radius+if e.boss{boss}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)*0.65}else{0.}&&Self::clear_segment03(at,e.p,obs){
                let dist=e.p.distance_to(at);let falloff=1.-0.36*(dist/radius).clamp(0.,1.);
                self.damage_enemy03(i,damage*falloff,false,0.,15,at);
                if used<seen.len(){seen[used]=e.z;used+=1;}else{over=true;}
            }
        }
        for i in 0..self.crates.len(){let c=self.crates[i];if c.hp>0.&&c.p.distance_to(at)<=radius&&Self::clear_segment03(at,c.p,obs){self.hit_crate03(i,damage,at);}}
        if !over{
            let n=if rank>=2{7}else{5};
            let dir=b.v.normalized_or_zero();for j in 0..n{let a=dir.rotated(j as f32*std::f32::consts::TAU/n as f32);
                self.fragment04(at,a,15,b.damage*0.22,0.,2,seen,used as u8);
            }
        }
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
    // Visual identity follows the actual projectile, including the original
    // hostile kind of reflected shots. Visual packets do not alter collision.
    fn projectile_impact1212(&mut self,b:&Bullet,p:Vector2,dir:Vector2,base:i32){
        // Mini-boss shots retain native damage kind but carry a new artwork
        // variant. Reflection stores that same variant as its negative marker.
        let mini=if (b.reflected||b.hostile)&&(100..=105).contains(&b.reflect_art1210){b.reflect_art1210}else if b.hostile{b.variant as i32}else{-1};
        if (100..=105).contains(&mini){
            let mode=match base{300=>0,420=>1,540=>2,580=>3,_=>0};
            let unit=if dir.length_squared()>0.0001{dir.normalized_or_zero()}else{Vector2::RIGHT};
            self.fx03(p,p+unit*10.,640+mode*6+mini-100,1.,b.damage);
            return;
        }
        let key=if b.hostile||b.reflected{64+if b.reflected{b.reflect_art1210.clamp(0,39)}else{b.k.clamp(0,39)}}
            else{match b.variant{70=>51,72=>52,73=>53,74=>54,_=>b.k.clamp(0,50)}};
        let code=if base>=540{base+(key-64).clamp(0,39)}else{base+key};
        let unit=if dir.length_squared()>0.0001{dir.normalized_or_zero()}else{Vector2::RIGHT};
        self.fx03(p,p+unit*10.,code,1.,b.damage);
    }
    fn block114(&mut self,b:&mut Bullet,obs:&[(f32,f32,f32,f32)])->bool{
        if self.guard114<=0. || !b.hostile || b.life<=0. {return false;}
        let delta=b.p-self.p;
        if delta.length()>self.guard_len114 || delta.normalized_or_zero().dot(self.guard_dir114)<self.guard_cone114 ||
           !Self::clear_segment03(self.p,b.p,obs){return false;}
        if self.audio1217.len()<1536 {self.audio1217.extend([2.,self.guard_id114 as f32,b.p.x,b.p.y,self.guard_reflect1210 as i32 as f32,0.,0.,0.]);}
        self.blocks114=self.blocks114.wrapping_add(1);self.reflect_fx=0.33;self.tutorial_guard1214(self.guard_reflect1210);
        // Prefer the actual shooter where known, otherwise a visible enemy
        // in the returning direction. A missed return stays a real projectile.
        let mut out=(-b.v).normalized_or_zero();
        if out.length_squared()<0.01{out=self.guard_dir114;}
        let owner=b.motion112.owner;
        let target=self.enemies.iter().filter(|e|e.hp>0.&&Self::clear_segment03(b.p,e.p,obs))
            .filter(|e|e.z==owner||b.p.direction_to(e.p).dot(out)>0.42)
            .min_by(|a,c|{let sa=if a.z==owner{-1.}else{a.p.distance_to(b.p)};let sc=if c.z==owner{-1.}else{c.p.distance_to(b.p)};sa.total_cmp(&sc)});
        if let Some(e)=target{let aimed=b.p.direction_to(e.p);if aimed.length_squared()>0.01{out=aimed;}}
        let mirror=self.have03(REL_MIRROR03);
        if self.guard_reflect1210{
            self.projectile_impact1212(b,b.p,out,580);
            b.v=out*(b.v.length()*1.14).clamp(280.,530.);
            b.damage=(b.damage*1.35+self.active_spec03().damage*0.48).clamp(2.4,8.5)*if mirror{1.25}else{1.};
            b.hostile=false;b.reflected=true;b.reflect_art1210=if (100..=105).contains(&b.reflect_art1210){b.reflect_art1210}else if (100..=105).contains(&b.variant){b.variant as i32}else{b.k};b.k=self.guard_id114.clamp(0,crate::melee126::MAX_WEAPON126);b.life=1.6;
            b.pierce=if mirror{1}else{0};b.bounces=0;b.chain=0;b.frost=0.;b.crit=false;
            b.last_target=0;b.hit_lock=0.;b.hits=[0;12];b.hit_count=0;b.variant=80;b.motion112=ShotMotion112::default();
        }else{
            // Common and uncommon melee guards absorb the projectile; it
            // remains hostile but expires before any further hit processing.
            self.projectile_impact1212(b,b.p,-b.v,540);b.life=0.;
        }
        if !self.guard_paid114 {
            self.guard_paid114=true;
            self.combo_hit03();
            if self.guard_id114==18{self.build110.mirror_charges=(self.build110.mirror_charges+1).min(3);self.build110.mirror_left=8.;self.build110.effect(18);}
            if self.has_relic110(11){self.build110.spark_left=2.5;self.build110.effect(11);}
            if self.have03(REL_MIRROR03){
                self.armor=(self.armor+0.34).min(3.);
                if self.have03(REL_DASH03){self.dash_cd=(self.dash_cd-0.18).max(0.);}
            }
        }
        true
    }
    fn projectile_enemy_hit119(&self,b:&Bullet,a:Vector2,q:Vector2)->Option<(usize,f32)>{
        let biome=self.order[self.floor as usize];let hits=b.hit_count.min(12)as usize;
        let radius=if matches!(b.k,9|12|44|46|48|49){2.1}else if matches!(b.k,5|8|14|15|17|19|36|41|43|45|47|50){2.4}else{1.5};
        let mut best=None;let mut nearest=1.0001f32;
        for (j,e) in self.enemies.iter().enumerate(){
            if e.hp<=0.||b.hits[..hits].contains(&e.z)||
                (crate::melee128::combo_wave128(b.variant)&&self.melee_combo128.seen(b.motion112.owner,e.z)){continue;}
            let (zones,n)=hitbox119::zones(biome,e.k,e.boss,e.phase);
            for z in &zones[..n]{
                if let Some(t)=hitbox119::ellipse_t([a.x,a.y],[q.x,q.y],[e.p.x+z[0],e.p.y+z[1]],[z[2]+radius,z[3]+radius]){
                    if t<nearest{nearest=t;best=Some((j,t));}
                }
            }
        }
        best
    }
    fn wall_t119(a:Vector2,q:Vector2,obs:&[(f32,f32,f32,f32)])->f32{
        let mut t=1.0001f32;
        let d=q-a;
        for (outside,edge,origin,delta) in [(q.x<30.,30.,a.x,d.x),(q.x>610.,610.,a.x,d.x),(q.y<50.,50.,a.y,d.y),(q.y>330.,330.,a.y,d.y)]{
            if outside{t=t.min(if delta.abs()>1e-6{((edge-origin)/delta).clamp(0.,1.)}else{0.});}
        }
        for &(x,y,w,h) in obs{
            if let Some(v)=hitbox119::rect_t([a.x,a.y],[q.x,q.y],[x,y],[x+w,y+h]){t=t.min(v);}
        }
        t
    }
    fn hit_projectile_enemy119(&mut self,b:&mut Bullet,j:usize,prev:Vector2,obs:&[(f32,f32,f32,f32)]){
        let hits=b.hit_count.min(12)as usize;
        let z=self.enemies[j].z;
        if hits>=12 {b.life=0.;return;}
        b.hits[hits]=z;b.hit_count+=1;b.last_target=z;b.hit_lock=0.16;
        self.projectile_impact1212(b,b.p,b.v,300);
        let old_capture=self.melee_combo128.capture;
        if crate::melee128::combo_wave128(b.variant){self.melee_combo128.capture=Some(b.motion112.owner);}
        let suppress_before=self.ult_suppress07;if b.variant==70{self.ult_suppress07=true;}
        if (b.k==19&&b.variant==90)||(b.k==43&&!b.reflected&&!b.hostile){self.mark_poison110(j,prev);}
        let direct=matches!(b.variant,80|90|91|92)||(b.k==14&&(20..=23).contains(&b.variant))||(b.k==15&&(10..=13).contains(&b.variant));
        let old_contact=self.hit_contact129;
        if (27..=50).contains(&b.k){self.hit_contact129=Some(b.p);}
        let dealt=if direct{self.direct_hit110(j,b.damage,b.crit,b.frost,b.k,prev,&obs)}else{self.damage_enemy03(j,b.damage,b.crit,b.frost,b.k,prev)};
        self.hit_contact129=old_contact;
        let chain=b.chain.saturating_add(if b.crit&&self.have03(REL_LINK03){1}else{0});
        if dealt>0.&&chain>0 {self.chain03(j,b.damage,chain,&obs);}
        self.ult_suppress07=suppress_before;
        self.melee_combo128.capture=old_capture;
        let at=b.p;if self.special_impact129(b,at,Some(z),obs){return;}
        if dealt>0.&&b.k==10{self.push_tide_enemy04(j,b.v,dealt);}
        if dealt>0.&&b.k==19&&b.variant==90{self.poison_cloud110(b.p,z,&obs);b.life=0.;return;}
        if dealt>0.&&b.k==14&&(20..=23).contains(&b.variant){self.acid_split04(*b,b.p,b.v,z);b.life=0.;return;}
        if dealt>0.&&b.k==15&&(10..=13).contains(&b.variant){self.burst_star04(*b,b.p,z,obs);b.life=0.;return;}
        if b.reflected&&self.have03(REL_MIRROR03)&&dealt>0.{self.armor=(self.armor+0.12).min(3.);}
        if b.pierce>0{b.pierce-=1;b.damage*=0.94;}else{b.life=0.;}
    }
    pub(super) fn projectiles03(&mut self,d:f32){
        let obs=Self::obstacles(self.shape());let count=self.bullets.len();
        // Swept motion: even the 650 px/s rail crosses no more than 4.5 px
        // per collision test. Stable target IDs prevent repeat damage while
        // a pierced projectile is still inside an enemy.
        for i in 0..count{
            let mut b=self.bullets[i];b.life-=d;b.hit_lock=(b.hit_lock-d).max(0.);
            let begin=b.p;
            if self.block114(&mut b,&obs){self.bullets[i]=b;continue;}
            self.step_phrase_shot112(&mut b,d);self.steer_ranged129(&mut b,d);
            if b.life<=0.{let at=b.p;if self.special_impact129(&mut b,at,None,&obs){self.bullets[i]=b;continue;}if !b.hostile&&b.k==15&&(10..=13).contains(&b.variant){self.burst_star04(b,b.p,0,&obs);}if !b.hostile&&b.k==19&&b.variant==90{self.poison_cloud110(b.p,0,&obs);}self.bullets[i]=b;continue;}
            let n=((b.v.length()*d/4.5).ceil()as usize).max(1).min(24);let step=d/n as f32;
            for _ in 0..n{
                if b.life<=0.{break;}
                let prev=b.p;let q=prev+b.v*step;
                // Earliest actual flight contact wins; no aim/target lock
                // can suppress a collision when the reticle is behind an enemy.
                let crate_contact=self.crates.iter().enumerate().filter(|(_,c)|c.hp>0.)
                    .filter_map(|(j,c)|self.cover_hit_t119(*c,prev,q).map(|t|(j,t)))
                    .min_by(|a,b|a.1.total_cmp(&b.1));
                let normal=Self::block_normal03(prev,q,&obs);
                let wall_t=if !b.hostile||normal.is_some(){Self::wall_t119(prev,q,&obs)}else{1.0001};
                if !b.hostile{
                    if let Some((j,t))=self.projectile_enemy_hit119(&b,prev,q){
                        let cover_t=crate_contact.map(|(_,v)|v).unwrap_or(1.0001);
                        if t<wall_t&&t<cover_t{
                            b.p=prev+(q-prev)*t;
                            self.hit_projectile_enemy119(&mut b,j,prev,&obs);
                            continue;
                        }
                    }
                }
                if let Some(normal)=normal.filter(|_|wall_t<=crate_contact.map(|(_,v)|v).unwrap_or(1.0001)){
                    let contact=prev+(q-prev)*wall_t.clamp(0.,1.);
                    self.projectile_impact1212(&b,contact,normal,420);
                    if self.special_impact129(&mut b,prev,None,&obs){continue;}
                    if !b.hostile&&b.k==19&&b.variant==90{self.poison_cloud110(prev,0,&obs);b.life=0.;continue;}
                    if !b.hostile&&b.k==14&&(20..=23).contains(&b.variant){self.acid_split04(b,prev,normal.normalized_or_zero(),0);b.life=0.;continue;}
                    if !b.hostile&&b.k==15&&(10..=13).contains(&b.variant){self.burst_star04(b,prev,0,&obs);b.life=0.;continue;}
                    if !b.hostile&&b.bounces>0 {
                        if normal.x.abs()>0.01{b.v.x*=-1.;}if normal.y.abs()>0.01{b.v.y*=-1.;}
                        b.p=prev+normal*0.45;b.bounces-=1;b.damage*=if b.k==11{1.08}else if b.k==40{1.07}else{0.90};b.life-=0.035;
                        self.fx03(q,prev,if matches!(b.k,11|40){13}else{0},0.22,b.damage);
                    }else{b.life=0.;}continue;
                }
                b.p=q;
                // Breakables absorb projectiles on the same authoritative
                // positions the renderer shows. Only a genuinely destroyed
                // crate may be penetrated by an already-piercing shot.
                if let Some((ci,contact))=crate_contact{
                    b.p=prev+(q-prev)*contact;
                    self.projectile_impact1212(&b,b.p,-b.v,420);
                    let old_capture=self.melee_combo128.capture;
                    if crate::melee128::combo_wave128(b.variant){self.melee_combo128.capture=Some(b.motion112.owner);}
                    self.hit_crate03(ci,b.damage,prev);
                    self.melee_combo128.capture=old_capture;
                    let at=b.p;if self.special_impact129(&mut b,at,None,&obs){continue;}
                    if !b.hostile&&b.k==19&&b.variant==90{self.poison_cloud110(b.p,0,&obs);b.life=0.;continue;}
                    if !b.hostile&&b.k==14&&(20..=23).contains(&b.variant){self.acid_split04(b,b.p,b.v,0);b.life=0.;continue;}
                    if !b.hostile&&b.k==15&&(10..=13).contains(&b.variant){self.burst_star04(b,b.p,0,&obs);b.life=0.;continue;}
                    if !b.hostile&&self.crates[ci].hp<=0.&&b.pierce>0{b.pierce-=1;b.damage*=0.92;}
                    else{b.life=0.;}continue;
                }
                if b.hostile{
                    if self.block114(&mut b,&obs){break;}
                    if b.p.distance_to(self.p)<8.6{self.projectile_impact1212(&b,b.p,b.v,300);self.hurt_from103(b.damage.max(0.1),2,b.v);b.life=0.;}
                }
            }
            if !b.hostile&&matches!(b.k,9|12|44|48|49)&&begin.distance_to(b.p)>1.0{self.fx03(begin,b.p,if matches!(b.k,12|44|48){14}else{7},0.13,b.damage);}
            self.bullets[i]=b;
        }
        self.guard114=(self.guard114-d).max(0.);self.bullets.retain(|b|b.life>0.);self.crates.retain(|c|c.hp>0.);
    }
    pub(super) fn defeated03(&mut self,p:Vector2){
        self.kill+=1;
        let pressure=self.room_resource_pressure110();
        // Keep boss/Rush/summoned enemy reward stream unchanged, reduce
        // ordinary-room coin volume to three out of four on average.
        if !pressure||self.rng.range(4)!=0{self.push_drop129(p,0);}
        let energy_roll=self.rng.range(3)==0;
        // A caster must collect the same real energy orb from harder mobs
        // rather than being stranded at zero energy. Existing RNG rolls and
        // all boss/minion/ordinary loot rates otherwise remain unchanged.
        let low_caster=pressure&&self.active_spec03().cost>0.0&&self.energy<58.0;
        if energy_roll||low_caster{self.push_drop129(p+Vector2::new(6.,0.),1);}
        // Ordinary drops are rarer. Boss arena hearts are supplied only by the
        // single deliberate boss milestone, not multiplied by summons/crates.
        let heart_roll=self.rng.range(if pressure{36}else{32})==0;
        if heart_roll&&!self.rooms[self.room].is_some_and(|r|r.kind==4){self.push_drop129(p+Vector2::new(-4.,5.),2);}
        self.ammo_drop110(p);
        if self.have03(REL_BLOOD03)&&self.kill%4==0{
            let heal=if self.have03(REL_HEART03){0.85}else{0.65};
            self.hp=(self.hp+heal).min(self.max_hp);self.fx03(p,self.p,11,0.33,heal);
        }
    }
    // Place actual pickups on traversable floor, not the boss's body or a
    // blocked pillar. Spawn only when a milestone is earned.
    fn supply_point118(&self,boss:Vector2)->Option<Vector2>{
        let p=self.p;let obs=Self::obstacles(self.shape());let mut best=None;let mut best_score=-1e30;
        let base=(p-boss).normalized_or_zero();
        for r in [48.,65.,82.]{
            for j in 0..16{
                let a=j as f32*std::f32::consts::TAU/16.;let v=Vector2::new(a.cos(),a.sin());
                let q=p+v*r;
                if !self.valid(q,5.)||q.distance_to(boss)<self.boss_radius04()+15.||!Self::clear_segment03(p,q,&obs){continue;}
                let mut score=base.dot(v)*9.-(r-56_f32).abs()*0.16;
                for d in &self.drops{if d.p.distance_to(q)<14.{score-=20.;}}
                if self.supply_danger118(q){score-=40.;}
                if score>best_score{best_score=score;best=Some(q);}
            }
        }
        best
    }
    pub(super) fn tick_boss_supply118(&mut self,d:f32){
        if self.dead||self.win||self.unlocked||self.corridor_dir>=0||!self.rooms[self.room].is_some_and(|r|r.kind==4){return;}
        let Some(e)=self.enemies.iter().find(|e|e.boss&&e.hp>0.).copied() else{return;};
        self.boss_supply118.observe(e.z,d);
        let fraction=(e.hp/e.max.max(0.01)).clamp(0.,1.);
        let mana_present=self.drops.iter().any(|d|d.k==1);
        if let Some(slot)=self.boss_supply118.next_mana(fraction){
            let point=if self.drops.len()<96{self.supply_point118(e.p)}else{None};
            if let Some(q)=point{
                self.push_drop129(q,1);self.boss_supply118.commit_mana(slot);self.fx03(q,q,11,0.33,1.);
            }else{self.boss_supply118.block_mana120(slot,d,mana_present);}
        }else{self.boss_supply118.clear_mana_block120();}
        if self.drops.len()>=96{return;}
        let heart=self.drops.iter().any(|d|d.k==2);
        if let Some(slot)=self.boss_supply118.next_heart(fraction,self.max_hp-self.hp,heart){
            if let Some(q)=self.supply_point118(e.p){
                self.push_drop129(q,2);self.boss_supply118.commit_heart(slot);self.fx03(q,q,11,0.33,2.);
            }
        }
    }
    // Exact pillar intersection plus narrow cover sampling; pickups never
    // tunnel through an obstacle, even if a hero passes on the opposite side.
    fn drop_path123(&self,a:Vector2,b:Vector2,obs:&[(f32,f32,f32,f32)])->bool{
        if !a.x.is_finite()||!a.y.is_finite()||!b.x.is_finite()||!b.y.is_finite(){return false;}
        let aa=[a.x,a.y];let bb=[b.x,b.y];
        if [a,b].iter().any(|q|q.x<39.||q.x>601.||q.y<66.||q.y>317.){return false;}
        if obs.iter().any(|&r|crate::magnet123::blocked_rect123(aa,bb,r,1.0)){return false;}
        let n=((b-a).length()/2.0).ceil().max(1.).min(128.) as usize;
        for j in 0..=n{
            if !self.destructible_cover_valid110(a+(b-a)*(j as f32/n as f32),1.){return false;}
        }
        true
    }
    pub(super) fn push_drop129(&mut self,p:Vector2,k:i32){
        self.pickup_token129=(self.pickup_token129%16_000_000)+1;
        self.drops.push(Drop::new(p,k,self.pickup_token129));
    }
    pub(super) fn collect_drops03(&mut self,d:f32,previous:Vector2){
        let p=self.p;let relic=self.have03(REL_MAGNET03);
        let radius=crate::magnet123::Magnet123::radius(relic);
        let leash=crate::magnet123::Magnet123::leash(relic);
        let obs=Self::obstacles(self.shape());
        let mut i=0;
        while i<self.drops.len(){
            self.drops[i].vel129=Vector2::ZERO;
            if (self.drops[i].k==5&&!self.can_ammo110())||(self.drops[i].k==2&&self.hp>=self.max_hp&&self.rooms[self.room].is_some_and(|r|r.kind==4)){
                self.drops[i].magnet123.reset();i+=1;continue;
            }
            let at=self.drops[i].p;let delta=p-at;let dist=delta.length();
            if dist>leash{self.drops[i].magnet123.reset();i+=1;continue;}
            let clear=self.drop_path123(at,p,&obs);
            if !clear{self.drops[i].magnet123.reset();i+=1;continue;}
            // The nearest point of the real per-tick movement segment catches
            // fast close passes instead of dropping attraction on a short dash.
            let pass=crate::magnet123::closest_pass123([previous.x,previous.y],[p.x,p.y],[at.x,at.y]);
            let nearest=Vector2::new(pass[0],pass[1]);
            let near=dist<=radius||(nearest.distance_to(at)<=radius&&self.drop_path123(at,nearest,&obs));
            let amount=self.drops[i].magnet123.advance(dist,near,clear,d,relic);
            self.drops[i].p=at+delta.normalized_or_zero()*amount;
            self.drops[i].vel129=(self.drops[i].p-at)/d.max(0.00001);
            // Inventory changes only when the moving pickup reaches the hero.
            // No invisible grant at the attraction boundary.
            if self.drops[i].p.distance_to(p)<=8.{
                let item=self.drops.swap_remove(i);
                match item.k{
                    0=>self.coins+=1,
                    1=>self.energy=(self.energy+if self.have03(REL_POWER03){10.}else{7.}).min(100.),
                    2=>self.hp=(self.hp+if self.have03(REL_HEART03){1.4}else{1.0}).min(self.max_hp),
                    3=>self.armor=(self.armor+0.8).min(3.),
                    4=>{if self.grant_relic03()<0{self.coins+=6;self.energy=(self.energy+15.).min(100.);}},
                    5=>{if self.restore_ammo110(2){self.dungeon_event=9;}},
                    _=>{}
                }
                if self.pickup_events129.len()>=128{self.pickup_events129.remove(0);}
                self.pickup_events129.push(PickupEvent129{serial:item.token129,k:item.k,at:item.p,player:p,age:0.});
                // New dedicated catch visuals observe the actual grant event;
                // old generic pickup spark suppressed only on collection.
            }else{i+=1;}
        }
    }
    pub(super) fn combat_data03_impl(&self)->PackedFloat32Array{
        let s=self.active_spec03();let duration=self.charge_duration129_impl(self.weapon[self.slot],self.rarity[self.slot]);let charging=duration>0.;
        let fraction=if charging{(self.charge04/duration.max(0.01)).clamp(0.,1.)}else{0.};
        PackedFloat32Array::from(&[self.rarity[0]as f32,self.rarity[1]as f32,s.mag as f32,
            self.combo as f32,self.combo_time,s.crit*100.,self.crit_fx,self.reflect_fx,self.relic as f32,s.damage,s.rate+duration,s.cost,fraction][..])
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

// Actual reserve magazine/refill and flawless run data.
include!("resources110.rs");
