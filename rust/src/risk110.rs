//! Optional campaign side rooms, independent deterministic content stream.
use super::*;

pub(super) const RISK_CURSED110:i32=8;
pub(super) const RISK_TRIAL110:i32=9;
pub(super) const RISK_CHAMPION110:i32=10;
const START110:usize=14;
const HP_COST110:f32=1.5;
const REACH110:f32=30.;
const RISK_CENTER110:Vector2=CENTER;

#[derive(Clone,Copy,Debug)]
pub(super) struct RiskProgress110{
    room:usize,
    started:f32,
    pub(super) elite:u32,
    pulse_at:f32,
    pulse_serial:u32,
}
impl Default for RiskProgress110{
    fn default()->Self{Self{room:36,started:0.,elite:0,pulse_at:0.,pulse_serial:0}}
}
pub(super) fn mix110(mut n:u64)->u64{
    n=n.wrapping_add(0x9E3779B97F4A7C15);
    n=(n^(n>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
    n=(n^(n>>27)).wrapping_mul(0x94D049BB133111EB);
    n^(n>>31)
}
pub(super) fn kind110(k:i32)->bool{matches!(k,8|9|10)}
pub(super) fn profile110(shape:i32)->i32{
    if (36..66).contains(&shape){1+(shape-36)%3}else{0}
}
/// Native obstacles for three new layout families per biome. Every cardinal
/// approach, the central interaction tile and all reserved arrival points stay
/// open with radius 10 clearance. The material/geometry differs by biome.
pub(super) fn layout110(shape:i32)->Vec<(f32,f32,f32,f32)>{
    if (66..=68).contains(&shape){
        return match shape{
            66=>vec![(166.,109.,36.,43.),(438.,109.,36.,43.),(166.,226.,36.,42.),(438.,226.,36.,42.)],
            67=>vec![(112.,102.,32.,32.),(112.,243.,32.,32.),(496.,102.,32.,32.),(496.,243.,32.,32.),(236.,94.,24.,34.),(380.,248.,24.,34.)],
            _=>vec![(115.,103.,62.,26.),(463.,103.,62.,26.),(115.,250.,62.,26.),(463.,250.,62.,26.)],
        };
    }
    if !(36..66).contains(&shape){return vec![];}
    let n=shape-36;let b=n/3;let profile=n%3;
    let dx=[0.,9.,-13.,15.,-5.,17.,-11.,8.,-8.,12.][b as usize];
    let dy=[0.,-7.,5.,8.,-3.,6.,-5.,3.,7.,-6.][b as usize];
    let mut r=match profile {
        // Tight but flankable ambush chambers, inward staggered barricades.
        0=>vec![(106.+dx,101.+dy,78.,24.),(183.+dx,102.+dy,24.,47.),
                (106.+dx,234.-dy,78.,24.),(183.+dx,213.-dy,24.,44.),
                (431.-dx,103.-dy,24.,46.),(455.-dx,102.-dy,78.,24.),
                (431.-dx,211.+dy,24.,47.),(455.-dx,235.+dy,78.,24.)],
        // Reinforcement hall: offset columns and protected lanes.
        1=>vec![(103.+dx,99.+dy,33.,57.),(177.-dx,130.,28.,26.),
                (226.+dx,236.-dy,32.,32.),(97.-dx,241.-dy,34.,36.),
                (504.-dx,100.-dy,33.,58.),(435.+dx,222.,28.,27.),
                (382.-dx,95.+dy,32.,32.),(509.+dx,241.+dy,34.,36.)],
        // Crossfire arena: long diagonal cover with broad interleaved angles.
        _=>vec![(115.+dx,112.+dy,112.,22.),(155.-dx,230.-dy,84.,25.),
                (413.-dx,112.-dy,112.,22.),(401.+dx,231.+dy,84.,25.),
                (256.+dx*0.25,93.,24.,28.),(360.-dx*0.25,254.,24.,28.)],
    };
    // Hand-tuned additional silhouettes, not a reskin of one obstacle set.
    match b{
        0=>r.push((88.,201.,25.,21.)),
        1=>{r.push((251.,143.,18.,22.));r.push((370.,211.,18.,22.));},
        2=>{r.push((243.,281.,34.,17.));r.push((363.,71.,34.,17.));},
        3=>{r.push((80.,253.,23.,23.));r.push((537.,94.,23.,23.));},
        4=>r.push((238.,93.,18.,17.)),
        5=>{r.push((246.,255.,24.,23.));r.push((370.,99.,24.,23.));},
        6=>{r.push((77.,114.,23.,29.));r.push((540.,246.,23.,29.));},
        7=>{r.push((92.,91.,19.,25.));r.push((528.,262.,19.,25.));},
        8=>{r.push((242.,151.,22.,24.));r.push((376.,204.,22.,24.));},
        _=>{r.push((249.,104.,18.,19.));r.push((372.,242.,18.,19.));},
    }
    r
}
impl VaultCore{
    fn risk_hash110(&self,room:usize)->u64{
        mix110((self.seed as u64)^((self.floor as u64+1).wrapping_mul(0xA0761D6478BD642F))^(room as u64).wrapping_mul(0xE7037ED1A0B428DB))
    }
    pub(super) fn apply_room_layout110(&self,kind:i32,shape:i32,depth:i32)->i32{
        if kind!=1{return shape;}
        // Preserve existing per-room RNG draw count and floor-independent
        // seed reproducibility; introduce new layouts on ~half of ordinary halls.
        let h=mix110(self.rng.0^((depth as u64+1).wrapping_mul(0xD6E8FEB86659FD93)));
        if h%100<53{36+self.order[self.floor as usize].clamp(0,9)*3+((h>>16)%3)as i32}else{shape}
    }
    pub(super) fn assign_risk_rooms110(&mut self,visible:&[usize],critical:&[usize],boss:usize){
        if self.rush08.active(){return;}
        let floor=self.floor.max(0);
        // Existing graph, no shortcut or mandatory risk. Eligible room must
        // be an actual ordinary leaf outside the selected shortest boss route.
        let mut leaves:Vec<(usize,u64)>=visible.iter().copied().filter(|i|*i!=START110&&*i!=boss&&!critical.contains(i))
            .filter_map(|i|self.rooms[i].filter(|r|r.kind==1&&r.links.count_ones()==1&&r.depth>=2).map(|_|(i,self.risk_hash110(i))))
            .collect();
        leaves.sort_by_key(|(_,h)|*h);
        let h=self.risk_hash110(START110);
        // The first floors teach each room type gradually, later floors may
        // have two different optional encounters. Never more than two/floor.
        let kinds:Vec<i32>=if floor==0{vec![if h%3==0{9}else{8}]}
            else if floor==1{vec![if h%3==0{8}else{9}]}
            else if h%5==0{vec![10,if h%2==0{8}else{9}]}
            else if h%5==1{vec![10]}
            else{vec![if h%2==0{8}else{9}]};
        for ((i,hash),kind) in leaves.into_iter().zip(kinds){
            let mut r=self.rooms[i].unwrap();
            let count=if self.floor>=4||self.order[self.floor as usize]>=4{16}else{10};
            let ids:Vec<i32>=self.weapon_pool110(count).into_iter().filter(|id|!self.weapon.contains(id)).collect();
            let weapon=if kind==9{-1}else{ids[crate::weapon129::weighted_index129(&ids,hash>>9)]};
            let rank=if kind==8{if floor>=3||hash%4==0{3}else{2}}else if kind==10{if self.difficulty117()>=6.&&hash%3==0{3}else{2}}else{0};
            r.kind=kind;r.shape=66+(kind-8);r.cleared=true;r.loot=false;
            r.offers=[weapon,((hash>>25)%3)as i32,0];r.offer_rarity=[crate::weapon129::actual_grade129(weapon,rank),0,0];r.bought=0;
            self.rooms[i]=Some(r);
        }
    }
    pub(super) fn risk_reset110(&mut self){self.risk110=RiskProgress110::default();}
    fn risk_limit110(&self)->f32{45.+self.difficulty117()*3.}
    fn risk_coins110(&self,kind:i32)->i32{match kind{8=>6+self.floor,9=>8+self.floor*2,10=>10+self.floor,_=>0}}
    fn risk_bonus110(&self)->i32{6+self.floor/2}
    pub(super) fn risk_waves110(&self,r:Room,normal:i32)->i32{
        if self.rush08.active()||r.kind!=1||r.cleared{return normal;}
        self.ordinary_waves1210(r)
    }
    pub(super) fn risk_room_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room] else{return PackedFloat32Array::new();};
        if !kind110(r.kind){return PackedFloat32Array::new();}
        let phase=r.bought;
        let remaining=if r.kind==9{
            if phase==0{self.risk_limit110()}else if phase==1{(self.risk_limit110()-(self.t-self.risk110.started)).max(0.)}else{0.}
        }else{0.};
        let bonus=if r.kind==9{if phase<2{self.risk_bonus110()}else{r.offers[2].max(0)}}else{0};
        PackedFloat32Array::from(&[r.kind as f32,phase as f32,RISK_CENTER110.x,RISK_CENTER110.y,
            r.offers[0]as f32,r.offer_rarity[0]as f32,self.risk_coins110(r.kind)as f32,
            if r.kind==8{HP_COST110}else{0.},self.wave as f32,self.waves as f32,remaining,bonus as f32,
            self.enemies.iter().any(|e|e.z==self.risk110.elite&&e.hp>0.) as u8 as f32,r.offers[1]as f32][..])
    }
    pub(super) fn risk_room_map_data110(&self)->PackedInt32Array{
        if self.rush08.active(){return PackedInt32Array::new();}
        let mut data=Vec::new();
        for (i,r) in self.rooms.iter().enumerate(){if let Some(r)=r{
            if !r.hidden&&kind110(r.kind){data.extend([i as i32,r.kind,r.bought as i32]);}
        }}
        PackedInt32Array::from(data.as_slice())
    }
    pub(super) fn champion_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.risk110.elite==0{return PackedFloat32Array::new();}
        let mut data=Vec::new();
        for e in self.enemies.iter().filter(|e|e.z==self.risk110.elite&&!e.boss&&e.hp>0.){
            data.extend([e.p.x,e.p.y,e.k as f32,e.hp,e.max,self.rooms[self.room].unwrap().offers[1]as f32,e.z as f32]);
        }
        PackedFloat32Array::from(data.as_slice())
    }
    pub(super) fn room_event_data110(&self)->PackedInt32Array{
        if self.rush08.active()||self.corridor_dir>=0{return PackedInt32Array::new();}
        let Some(r)=self.rooms[self.room]else{return PackedInt32Array::new();};
        let count=self.crates.iter().filter(|c|c.hp>0.).count()as i32;
        let profile=if r.kind==1{profile110(r.shape)}else{0};
        PackedInt32Array::from(&[profile,self.wave,self.waves,count,self.risk110.elite as i32][..])
    }
    pub(super) fn risk_interact110(&mut self,choice:i32)->bool{
        if self.rush08.active(){return false;}
        let Some(mut r)=self.rooms[self.room]else{return false;};
        if !kind110(r.kind){return false;}
        if choice!=0||self.dead||self.win||self.corridor_dir>=0||!self.unlocked||self.p.distance_to(RISK_CENTER110)>REACH110{return true;}
        if r.bought==0{
            // True voluntary sacrifice, bypasses armour and cannot kill. The
            // price and reward are exposed before F, never consumed on entry.
            if r.kind==8&&self.hp<=HP_COST110+1.{self.dungeon_event=30;return true;}
            if r.kind==8{self.hp-=HP_COST110;}
            self.risk110=RiskProgress110{room:self.room,started:self.t,elite:0,pulse_at:self.t+1.4,pulse_serial:0};
            r.bought=1;r.cleared=false;r.loot=false;self.rooms[self.room]=Some(r);self.unlocked=false;
            self.wave=1;self.waves=if r.kind==9{3}else{1};
            self.bullets.clear();self.cancel_ultimate07();self.setup_traps03();
            self.spawn_wave();self.dungeon_event=31;
        }else if r.bought==2{
            // Exactly once, after actual enemies/waves have died.
            if r.offers[0]>=0&&!self.equip_reward_at124(r.offers[0],r.offer_rarity[0],RISK_CENTER110,true){self.dungeon_event=47;return true;}
            self.coins+=self.risk_coins110(r.kind)+r.offers[2].max(0);
            r.bought=3;r.loot=true;self.rooms[self.room]=Some(r);if self.dungeon_event!=48{self.dungeon_event=33;}
        }else if r.bought==3{self.dungeon_event=7;}
        true
    }
    pub(super) fn risk_cleared110(&mut self){
        if self.rush08.active(){return;}
        let Some(mut r)=self.rooms[self.room]else{return;};
        if !kind110(r.kind)||r.bought!=1||self.risk110.room!=self.room{return;}
        r.bought=2;r.offers[2]=if r.kind==9&&self.t-self.risk110.started<=self.risk_limit110(){self.risk_bonus110()}else{0};
        self.rooms[self.room]=Some(r);self.risk110.elite=0;self.dungeon_event=32;
    }
    pub(super) fn risk_spawn_wave110(&mut self)->bool{
        if self.rush08.active(){return false;}
        let r=self.rooms[self.room].unwrap();
        let profile=if r.kind==1{profile110(r.shape)}else{0};
        if !kind110(r.kind)&&profile==0{return false;}
        let floor=self.difficulty117() as usize;
        let kind=r.kind;
        let variant=if kind110(kind){r.offers[1].clamp(0,2)}else{0};
        let mini=kind==1&&self.try_miniboss_spawn1214();
        let (count,champion)=match kind{
            1=>(if mini{self.ordinary_mobs1210(r).saturating_sub(2).max(2)}else{self.ordinary_mobs1210(r)},false),
            8=>(3+floor/3,true),
            9=>(3+floor/3+self.wave.clamp(1,3)as usize/2,false),
            10=>(2+floor/4,true),
            _=>match profile{1=>(3+floor/3,false),2=>(3+floor/3,false),_=>(5+floor,false)},
        };
        if champion{
            if let Some(p)=self.choose_spawn03(13.,104.){
                let mut e=self.make_enemy03(p,variant,false,false);
                // Upgrade the local archetype, preserving its actual ordinary
                // AI and non-boss damage path; normal veteran mechanics apply.
                e.hp*=3.2;e.max=e.hp;e.phase=6;e.cool=0.9;
                self.risk110.elite=e.z;self.enemies.push(e);
            }
        }
        let flanks=[Vector2::new(91.,173.),Vector2::new(549.,203.),Vector2::new(99.,211.),Vector2::new(541.,166.),Vector2::new(257.,271.),Vector2::new(384.,101.)];
        let rotate=self.rng.range(3);
        for i in 0..count{
            let default_k=if profile==3&&i%3!=0{(i%2+1)as i32}else{((i+rotate+self.wave as usize)%3)as i32};
            let k=if kind==1{self.room_profile_archetype112(default_k,profile,i)}else{default_k};
            let p=if kind==1{
                self.room_spawn112(k,i,count,if profile==1{82.}else{92.})
            }else if profile==1{
                // Distinct flanking ambush, genuinely spawned at opposite
                // sides when valid; fallback obeys the same collision/gap rules.
                let at=flanks[(i+(self.wave as usize)*2)%flanks.len()];
                if self.free_spawn03(at,10.,82.){Some(at)}else{self.choose_spawn03(10.,82.)}
            }else{self.choose_spawn03(10.,92.)};
            if let Some(p)=p{
                // Crossfire emphasises ranged archetypes (all biomes retain
                // their real native AI), not just count or recoloured enemies.
                let mut e=self.make_enemy03(p,k,false,false);
                if profile==1{e.cool=0.55+(i%3)as f32*0.22;}
                if profile==2{e.cool=0.8+(i%3)as f32*0.20;}
                if kind==1&&!mini{self.profile_specialist110(&mut e,i,count);}
                self.enemies.push(e);
            }
        }
        // No empty room auto-success due to unlucky spawn attempts.
        if self.enemies.is_empty(){
            if let Some(p)=self.choose_spawn03(9.,42.){
                let e=self.make_enemy03(p,variant,false,false);self.enemies.push(e);
            }
        }
        self.trap_clock03=self.trap_clock03.min(2.1);
        true
    }
    pub(super) fn risk_tick110(&mut self){
        if self.rush08.active()||self.risk110.room!=self.room||self.risk110.elite==0||self.unlocked||self.dead{return;}
        if self.t<self.risk110.pulse_at{return;}
        let Some(e)=self.enemies.iter().find(|e|e.z==self.risk110.elite&&e.hp>0.).copied()else{return;};
        let s=self.risk110.pulse_serial;let variant=self.rooms[self.room].unwrap().offers[1];
        self.risk110.pulse_serial=s.wrapping_add(1);self.risk110.pulse_at=self.t+3.0+if e.hp>e.max*0.5{0.55}else{0.};
        // Actual telegraphed native hazard, attached to champion's serial.
        // Old environmental/guardian IDs and collision behavior unchanged.
        let b=self.order[self.floor as usize];
        let disk=[0,1,2,3,19,20,31,22,23,42][b.clamp(0,9)as usize];
        let ring=[6,8,10,13,26,29,33,35,39,43][b.clamp(0,9)as usize];
        if (s+variant as u32)%2==0{
            self.ring03(ring,e.p,20.,7.,74.,0.88,1.05,1.15,e.z);
        }else{
            self.disk03(disk,self.p,23.,0.93,0.64,1.2,e.z);
        }
    }
    pub(super) fn destructible_cover_valid110(&self,p:Vector2,r:f32)->bool{
        // Boss arenas and all safe rooms preserve their original movement.
        if self.rush08.active()||!self.rooms[self.room].map(|q|q.kind==1||kind110(q.kind)||matches!(q.kind,12|13)).unwrap_or(false){return true;}
        !self.crates.iter().any(|c|c.hp>0.&&self.cover_hits110(*c,p,r))
    }
    pub(super) fn cover_count110(&self,base:u8)->u8{
        if self.rush08.active(){return base;}
        let r=self.rooms[self.room].unwrap();
        match r.kind{
            8=>6,9=>5,10=>4,12=>5,13=>3,
            1=>match profile110(r.shape){1=>8,2=>6,3=>4,_=>base},
            _=>base,
        }
    }
}
