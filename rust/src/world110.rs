//! World-side optional content for the campaign. No Rush or main boss mutation.
use super::*;
use crate::risk110::{mix110,kind110};

const START110:usize=14;
const SHRINE110:i32=11;
const RESCUE110:i32=12;
const VAULT_EXIT110:i32=13;
const PORTAL110:Vector2=Vector2::new(320.,106.);
const REACH110:f32=30.;

#[derive(Clone,Copy)]
struct MimicCorpse1210{ id:u32,p:Vector2,rank:i32,dir:i32 }

#[derive(Clone,Copy)]
struct FloorSnapshot110{
    rooms:[Option<Room>;36],room:usize,broken:[u64;36],flipped:[u64;36],vertical:[u64;36],
    chest:[u8;36],mimic_corpses1210:[Option<MimicCorpse1210>;36],rng:u64,
}
#[derive(Clone)]
pub(super) struct WorldProgress110{
    keys:i32,locked_claimed:i32,mimics:i32,shrines:i32,rescued:u32,rescues:i32,secret_wins:i32,flips:i32,
    combat_count:i32,flipped:[u64;36],vertical:[u64;36],chest:[u8;36],
    mimic:u32,mimic_heading1210:i32,mimic_corpses1210:[Option<MimicCorpse1210>;36],secret_source:usize,secret_done:bool,parent:Option<FloorSnapshot110>,branch:Option<FloorSnapshot110>,
}
impl Default for WorldProgress110{
    fn default()->Self{Self{keys:0,locked_claimed:0,mimics:0,shrines:0,rescued:0,rescues:0,secret_wins:0,flips:0,
        combat_count:0,flipped:[0;36],vertical:[0;36],chest:[0;36],mimic:0,mimic_heading1210:2,mimic_corpses1210:[None;36],secret_source:36,secret_done:false,parent:None,branch:None}}
}
pub(super) fn world_kind110(k:i32)->bool{matches!(k,11|12|13)}
impl VaultCore{
    pub(super) fn world_branch_active124(&self)->bool{self.world110.parent.is_some()}
    pub(super) fn world_reset110(&mut self){self.world110=WorldProgress110::default();}
    pub(super) fn world_floor_reset110(&mut self){
        self.world110.flipped=[0;36];self.world110.vertical=[0;36];self.world110.chest=[0;36];
        self.world110.mimic=0;self.world110.mimic_heading1210=2;self.world110.mimic_corpses1210=[None;36];self.world110.secret_source=36;self.world110.secret_done=false;
        self.world110.parent=None;self.world110.branch=None;
    }
    fn world_hash110(&self,i:usize)->u64{
        mix110((self.seed as u64)^((self.floor as u64+1).wrapping_mul(0xDB4F0B9175AE2165))^(i as u64).wrapping_mul(0xBBE0563303A4615F))
    }
    pub(super) fn assign_world_rooms110(&mut self,visible:&[usize],critical:&[usize],boss:usize){
        if self.rush08.active()||self.floor<1{return;}
        let h=self.world_hash110(START110);
        let kind=if self.floor%3==1{SHRINE110}else if h%3!=0{RESCUE110}else{SHRINE110};
        let candidate=visible.iter().copied().filter(|i|*i!=START110&&*i!=boss&&!critical.contains(i))
            .filter(|&i|self.rooms[i].map(|r|r.kind==1&&r.links.count_ones()==1&&r.depth>=2).unwrap_or(false))
            .min_by_key(|&i|self.world_hash110(i));
        if let Some(i)=candidate{
            let mut r=self.rooms[i].unwrap();r.kind=kind;r.shape=if kind==SHRINE110{66}else{67};
            r.cleared=true;r.loot=false;r.bought=0;
            let variant=(self.world_hash110(i)%5)as i32;
            r.offers=[-1,variant,0];r.offer_rarity=[0;3];self.rooms[i]=Some(r);
        }
    }
    pub(super) fn world_secret_source110(&mut self){
        if self.rush08.active()||self.floor<1{return;}
        if self.floor!=2&&self.world_hash110(START110)%3!=0{return;}
        self.world110.secret_source=(0..36).filter(|&i|self.rooms[i].map(|r|r.kind==6&&r.hidden).unwrap_or(false))
            .min_by_key(|&i|self.world_hash110(i)).unwrap_or(36);
    }
    pub(super) fn can_buy_key110(&self)->bool{false}
    pub(super) fn grant_key110(&mut self)->bool{false}
    pub(super) fn world_mimic_in_progress112(&self)->bool{self.world110.chest[self.room]==1}
    pub(super) fn world_data110(&self)->PackedInt32Array{
        let w=&self.world110;
        PackedInt32Array::from(&[if self.rush08.active(){0}else{w.keys},w.locked_claimed,w.mimics,w.shrines,w.rescued as i32,w.rescues,w.secret_wins,w.flips][..])
    }
    fn chest_cost110(&self,_r:Room)->i32{0}
    // The final enemy position, not the former chest's anchor, owns the reward.
    pub(super) fn world_chest_position1210(&self)->Vector2{
        self.world110.mimic_corpses1210[self.room].map(|c|c.p).unwrap_or(CENTER)
    }
    pub(super) fn world_mimic_claim_near1210(&self,choice:i32)->bool{
        if choice!=0||self.rush08.active()||self.dead||self.win||!self.unlocked||self.corridor_dir>=0{return false;}
        self.world110.mimic_corpses1210[self.room].is_some()&&
          self.rooms[self.room].map(|r|!r.loot&&matches!(r.kind,1|2)).unwrap_or(false)&&
          self.p.distance_to(self.world_chest_position1210())<=REACH110
    }
    // Read-only current-room corpse packet, includes claimed state even after loot.
    pub(super) fn mimic_corpse1210_impl(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0{return PackedFloat32Array::new();}
        let Some(c)=self.world110.mimic_corpses1210[self.room]else{return PackedFloat32Array::new();};
        let claimed=self.rooms[self.room].map(|r|r.loot).unwrap_or(true);
        PackedFloat32Array::from(&[c.id as f32,c.p.x,c.p.y,c.rank as f32,c.dir as f32,claimed as u8 as f32][..])
    }
    // Cosmetic direction only. Never mutates an enemy, reward, or game timing.
    pub(super) fn mimic_heading1210_impl(&mut self,id:i64,dir:i32){
        if id>0&&id as u32==self.world110.mimic&&self.world110.chest[self.room]==1&&self.enemies.iter().any(|e|e.z==id as u32&&e.hp>0.){
            self.world110.mimic_heading1210=dir.rem_euclid(8);
        }
    }
    // Called after real combat resolution and before the dead enemy is removed.
    // The native position is authoritative even when knockback and the fatal
    // hit both occur during one simulation tick.
    pub(super) fn capture_mimic_death1210(&mut self){
        if self.rush08.active()||self.world110.mimic==0||self.world110.chest[self.room]!=1{return;}
        let Some(e)=self.enemies.iter().find(|e|e.z==self.world110.mimic&&e.hp<=0.)else{return;};
        let rank=self.rooms[self.room].map(|r|if r.kind==1{r.offer_rarity[0].clamp(0,3)}else{1}).unwrap_or(1);
        self.world110.mimic_corpses1210[self.room]=Some(MimicCorpse1210{id:e.z,p:e.p,rank,dir:self.world110.mimic_heading1210});
    }
    pub(super) fn chest_lock_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room]else{return PackedFloat32Array::new();};
        if !matches!(r.kind,1|2)||(r.kind==1&&r.offers[0]<0){return PackedFloat32Array::new();}
        let state=self.world110.chest[self.room];
        let phase=if r.loot{3}else if state==1{1}else if state==2{2}else{0};
        let at=self.world_chest_position1210();
        PackedFloat32Array::from(&[at.x,at.y,r.kind as f32,if state>0||r.loot{0.}else{self.chest_cost110(r)as f32},
            phase as f32,self.world110.keys as f32][..])
    }
    pub(super) fn world_chest_gate110(&mut self,r:Room)->bool{
        if self.tutorial1214.active{return true;}
        if self.rush08.active()||!matches!(r.kind,1|2){return true;}
        if r.loot||self.world110.chest[self.room]==1{return false;}
        if self.world110.chest[self.room]==2{return true;}
        // Optional mimic still reveals only on a valid nearby interaction.
        // All chests are free; no key generation or spending remains.
        let mimic=self.world_hash110(self.room^0x21)%100<14;
        if mimic{
            if let Some(p)=if self.valid(CENTER,13.){Some(CENTER)}else{self.choose_spawn03(13.,48.)}{
                self.world110.chest[self.room]=1;
                let mut e=self.make_enemy03(p,2,false,false);e.hp*=1.8;e.max=e.hp;e.phase=0;e.cool=0.85;
                let v=self.p-p;self.world110.mimic_heading1210=if v.length_squared()<0.0001{2}else{(v.y.atan2(v.x)/std::f32::consts::FRAC_PI_4).round()as i32}.rem_euclid(8);
                self.world110.mimic=e.z;self.enemies.push(e);self.unlocked=false;self.wave=1;self.waves=1;
                self.rooms[self.room].as_mut().unwrap().cleared=false;self.setup_traps03();
                self.dungeon_event=35;return false;
            }
        }
        self.world110.chest[self.room]=2;true
    }
    pub(super) fn mimic_data110(&self)->PackedFloat32Array{
        if self.world110.mimic==0||self.corridor_dir>=0||self.rush08.active(){return PackedFloat32Array::new();}
        let Some(e)=self.enemies.iter().find(|e|e.z==self.world110.mimic&&e.hp>0.)else{return PackedFloat32Array::new();};
        PackedFloat32Array::from(&[e.p.x,e.p.y,e.hp,e.max,e.k as f32,e.z as f32][..])
    }
    pub(super) fn mimic_visual126_impl(&self)->PackedFloat32Array{ if self.world110.mimic==0||self.corridor_dir>=0||self.rush08.active(){return PackedFloat32Array::new();} let Some(e)=self.enemies.iter().find(|e|e.z==self.world110.mimic&&e.hp>0.)else{return PackedFloat32Array::new();}; let rarity=self.rooms[self.room].map(|r|if r.kind==1{r.offer_rarity[0].clamp(0,3)}else{1}).unwrap_or(1); PackedFloat32Array::from(&[e.z as f32,e.p.x,e.p.y,e.hp,e.max,e.cool,e.wind,e.attack as f32,e.motion,e.aim.x,e.aim.y,e.serial as f32,rarity as f32][..]) }
    pub(super) fn world_room_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room]else{return PackedFloat32Array::new();};
        if !world_kind110(r.kind){return PackedFloat32Array::new();}
        let cost=if r.kind==SHRINE110{6+self.floor}else{0};
        PackedFloat32Array::from(&[r.kind as f32,r.bought as f32,CENTER.x,CENTER.y,r.offers[1]as f32,cost as f32,self.wave as f32,self.waves as f32][..])
    }
    pub(super) fn world_room_interact110(&mut self,choice:i32)->bool{
        if self.rush08.active(){return false;}
        let Some(mut r)=self.rooms[self.room]else{return false;};
        if !world_kind110(r.kind){return false;}
        if self.dead||self.win||!self.unlocked||self.corridor_dir>=0||choice!=0||self.p.distance_to(CENTER)>REACH110{return true;}
        match r.kind{
            SHRINE110=>{
                if r.loot{self.dungeon_event=7;return true;}
                let price=6+self.floor;
                if self.coins<price{self.dungeon_event=6;return true;}
                let relic=self.grant_relic03();
                if relic<0&&self.hp>=self.max_hp&&self.armor>=3.&&self.energy>=100.{self.dungeon_event=7;return true;}
                self.coins-=price;
                if relic<0{self.hp=(self.hp+3.).min(self.max_hp);self.armor=3.;self.energy=(self.energy+35.).min(100.);}
                self.world110.shrines+=1;r.bought=3;r.loot=true;self.rooms[self.room]=Some(r);self.dungeon_event=36;
            }
            RESCUE110=>{
                if r.bought==0{
                    r.bought=1;r.cleared=false;self.rooms[self.room]=Some(r);self.unlocked=false;self.wave=1;self.waves=2;
                    self.bullets.clear();self.setup_traps03();self.spawn_wave();self.dungeon_event=37;
                }else if r.bought==2{
                    self.world110.rescues+=1;self.world110.rescued|=1u32<<r.offers[1].clamp(0,4);
                    self.coins+=5+self.floor/2;
                    r.bought=3;r.loot=true;self.rooms[self.room]=Some(r);self.dungeon_event=38;
                }else if r.bought==3{self.dungeon_event=7;}
            }
            VAULT_EXIT110=>{
                if r.cleared&&self.world110.parent.is_some(){self.world_leave_branch110(true);}
            }
            _=>{}
        }
        true
    }
    pub(super) fn world_spawn_wave110(&mut self)->bool{
        if self.rush08.active()||self.rooms[self.room].map(|r|r.kind!=RESCUE110).unwrap_or(true){return false;}
        let n=3+self.floor.max(0)as usize/3;
        let rot=self.rng.range(3);
        for i in 0..n{if let Some(p)=self.choose_spawn03(10.,92.){
            let mut e=self.make_enemy03(p,((rot+i)%3)as i32,false,false);e.cool=0.9+(i%3)as f32*0.18;self.enemies.push(e);
        }}
        true
    }
    pub(super) fn world_cleared110(&mut self){
        if self.rush08.active(){return;}
        let Some(mut r)=self.rooms[self.room]else{return;};
        if self.world110.chest[self.room]==1{
            self.world110.chest[self.room]=2;self.world110.mimic=0;self.world110.mimics+=1;self.dungeon_event=39;
            return; // mimic fight is not another ordinary clear/key farm
        }
        if r.kind==1{
            self.world110.combat_count+=1;
            // No keys are generated on room clears.
        }
        if r.kind==RESCUE110&&r.bought==1{r.bought=2;self.rooms[self.room]=Some(r);self.dungeon_event=45;}
    }
    pub(super) fn cover_flip_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        if !self.rooms[self.room].map(|r|r.kind==1||kind110(r.kind)||matches!(r.kind,12|13)).unwrap_or(false){return PackedFloat32Array::new();}
        let mut v=Vec::new();
        let mask=self.world110.flipped[self.room];let vert=self.world110.vertical[self.room];
        for c in self.crates.iter().filter(|c|c.hp>0.){
            let bit=1u64<<c.id;
            let status=if mask&bit==0{0.}else if vert&bit==0{1.}else{2.};
            v.extend([c.p.x,c.p.y,c.id as f32,status,c.hp,c.max,c.k as f32]);
        }
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn cover_hit_t119(&self,c:combat04::Crate03,a:Vector2,b:Vector2)->Option<f32>{
        let bit=1u64<<c.id;let solid=self.world110.flipped[self.room]&bit!=0&&!self.rush08.active();
        if !solid{let r=if c.k==2{11.}else{9.5};return hitbox119::ellipse_t([a.x,a.y],[b.x,b.y],[c.p.x,c.p.y],[r,r]);}
        let vertical=self.world110.vertical[self.room]&bit!=0;
        let half=if vertical{Vector2::new(5.,15.)}else{Vector2::new(15.,5.)};
        hitbox119::rect_t([a.x,a.y],[b.x,b.y],[c.p.x-half.x,c.p.y-half.y],[c.p.x+half.x,c.p.y+half.y])
    }
    pub(super) fn cover_hits110(&self,c:combat04::Crate03,p:Vector2,r:f32)->bool{
        let bit=1u64<<c.id;
        let solid=self.world110.flipped[self.room]&bit!=0&&!self.rush08.active();
        if !solid{return p.distance_squared_to(c.p)<(r+if c.k==2{11.}else{9.5}).powi(2);}
        let vertical=self.world110.vertical[self.room]&bit!=0;
        let half=if vertical{Vector2::new(5.,15.)}else{Vector2::new(15.,5.)};
        let delta=p-c.p;
        delta.x.abs()<half.x+r&&delta.y.abs()<half.y+r
    }
    pub(super) fn flip_cover_interact110(&mut self,choice:i32)->bool{
        if self.rush08.active()||self.dead||self.win||self.corridor_dir>=0||choice!=0{return false;}
        let Some(r)=self.rooms[self.room]else{return false;};
        if !(r.kind==1||kind110(r.kind)||matches!(r.kind,RESCUE110|VAULT_EXIT110)){return false;}
        // Never steal the central chest, altar or cage interaction.
        if self.p.distance_to(CENTER)<=REACH110{return false;}
        let mask=self.world110.flipped[self.room];
        let Some(c)=self.crates.iter().filter(|c|c.hp>0.&&mask&(1u64<<c.id)==0&&c.p.distance_to(self.p)<=29.)
            .min_by(|a,b|a.p.distance_squared_to(self.p).total_cmp(&b.p.distance_squared_to(self.p))).copied()else{return false;};
        let delta=self.p-c.p;let vertical=delta.x.abs()>delta.y.abs(); // barrier faces player
        let half=if vertical{Vector2::new(5.,15.)}else{Vector2::new(15.,5.)};
        if delta.x.abs()<half.x+6.&&delta.y.abs()<half.y+6.{self.dungeon_event=41;return true;}
        let obs=Self::obstacles03(r.shape);
        if c.p.x-half.x<45.||c.p.x+half.x>595.||c.p.y-half.y<72.||c.p.y+half.y>311.||
            obs.iter().any(|&(x,y,w,h)|c.p.x+half.x>x&&c.p.x-half.x<x+w&&c.p.y+half.y>y&&c.p.y-half.y<y+h)||
            self.crates.iter().any(|other|other.id!=c.id&&other.hp>0.&&(other.p.x-c.p.x).abs()<half.x+12.&&(other.p.y-c.p.y).abs()<half.y+12.){
            self.dungeon_event=41;return true;
        }
        let bit=1u64<<c.id;self.world110.flipped[self.room]|=bit;
        if vertical{self.world110.vertical[self.room]|=bit;}else{self.world110.vertical[self.room]&=!bit;}
        self.world110.flips+=1;self.dungeon_event=42;true
    }
    fn snapshot110(&self)->FloorSnapshot110{
        FloorSnapshot110{rooms:self.rooms,room:self.room,broken:self.crate_broken,flipped:self.world110.flipped,
            vertical:self.world110.vertical,chest:self.world110.chest,mimic_corpses1210:self.world110.mimic_corpses1210,rng:self.rng.0}
    }
    fn restore_floor110(&mut self,s:FloorSnapshot110){
        self.rooms=s.rooms;self.crate_broken=s.broken;self.world110.flipped=s.flipped;
        self.world110.vertical=s.vertical;self.world110.chest=s.chest;self.world110.mimic_corpses1210=s.mimic_corpses1210;self.rng=Rng(s.rng);self.world110.mimic=0;self.world110.mimic_heading1210=2;
        self.enter03(s.room,None);
    }
    fn create_branch110(&mut self){
        // A genuine separate five-room graph in the same guardian floor:
        // two side routes, a reward vestibule and a sealed optional final
        // encounter. Nothing is on the main critical route.
        self.rooms=[None;36];self.crate_broken=[0;36];self.world110.flipped=[0;36];
        self.world110.vertical=[0;36];self.world110.chest=[0;36];self.world110.mimic_corpses1210=[None;36];self.world110.mimic_heading1210=2;
        let biome=self.order[self.floor as usize].clamp(0,9);
        let room=|kind,links,depth,shape,clear|Room{kind,links,depth,shape,cleared:clear,visited:false,loot:false,hidden:false,
            offers:[-1;3],offer_rarity:[0;3],bought:0};
        self.rooms[14]=Some(room(0,2|4,0,0,true));
        self.rooms[15]=Some(room(1,8|2,1,36+biome*3+1,false));
        self.rooms[16]=Some(room(VAULT_EXIT110,8,2,68,false));
        self.rooms[20]=Some(room(1,1|2,1,36+biome*3+2,false));
        self.rooms[21]=Some(room(2,8,2,0,true));
        self.rng=Rng(mix110(self.world_hash110(self.world110.secret_source)^0xC6BC279692B5C323)|1);
        self.enter03(START110,None);
    }
    fn world_leave_branch110(&mut self,win:bool){
        let Some(parent)=self.world110.parent.take()else{return;};
        if win{
            if !self.world110.secret_done{self.world110.secret_done=true;self.world110.secret_wins+=1;
                self.coins+=12+self.floor*2;
                let id=self.grant_relic03();if id<0{self.hp=(self.hp+2.).min(self.max_hp);}}
            self.world110.branch=None;
        }else{self.world110.branch=Some(self.snapshot110());}
        self.restore_floor110(parent);self.p=PORTAL110;self.dungeon_event=if win{44}else{43};
    }
    pub(super) fn secret_floor_data110(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let active=self.world110.parent.is_some();
        if !active&&self.room!=self.world110.secret_source{return PackedFloat32Array::new();}
        let status=if self.world110.secret_done{3}else if active||self.world110.branch.is_some(){2}else{1};
        let total=if active{self.rooms.iter().flatten().count()}else{5};
        let cleared=if active{self.rooms.iter().flatten().filter(|r|r.visited&&r.cleared).count()}else{0};
        let p=if active{CENTER}else{PORTAL110};
        PackedFloat32Array::from(&[active as u8 as f32,self.world110.secret_source as f32,status as f32,p.x,p.y,total as f32,cleared as f32][..])
    }
    pub(super) fn secret_floor_interact110(&mut self,choice:i32)->bool{
        if self.rush08.active()||self.dead||self.win||!self.unlocked||self.corridor_dir>=0||choice!=0{return false;}
        if self.world110.parent.is_some(){
            if self.room==START110&&self.p.distance_to(CENTER)<=REACH110{self.world_leave_branch110(false);return true;}
            return false;
        }
        if self.room!=self.world110.secret_source||self.world110.secret_done||self.p.distance_to(PORTAL110)>REACH110{return false;}
        self.world110.parent=Some(self.snapshot110());
        if let Some(branch)=self.world110.branch.take(){self.restore_floor110(branch);}else{self.create_branch110();}
        self.dungeon_event=43;true
    }
}
