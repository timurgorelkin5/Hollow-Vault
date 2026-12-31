//! Native tutorial fixture progression. Each lesson uses the same real
//! input, weapon, collision, room, inventory and attack code as the campaign.
//! The caller owns a separate ephemeral VaultCore; no campaign/meta save.
use super::*;
const TUTORIAL_SEED1214:i64=12140077;
const REQUIRED1214:[u32;11]=[3,3,7,7,3,7,1,1,7,1,3];
#[derive(Clone,Default)]
pub(super) struct Tutorial1214{
    pub(super) active:bool,
    stage:usize,flags:u32,attempt:i32,finished:bool,
    target:u32,travel:f32,shot_at:f32,
}
#[derive(Clone,Copy)]
pub(super) struct TutorialBefore1214{
    p:Vector2,mag:i32,reload:f32,skill:f32,roll:f32,
    pickup:u32,room:usize,
}
impl VaultCore{
    pub(super) fn tutorial_data_impl1214(&self)->PackedInt32Array{
        let t=&self.tutorial1214;let stage=t.stage.min(10);
        let required=REQUIRED1214[stage];let complete=t.flags&required==required;
        PackedInt32Array::from(&[t.active as i32,stage as i32,t.flags as i32,required as i32,complete as i32,t.attempt,t.finished as i32][..])
    }
    fn tutorial_mark1214(&mut self,flag:u32){
        if self.tutorial1214.active{self.tutorial1214.flags|=flag;}
    }
    fn tutorial_room1214(kind:i32,depth:i32,links:u8,shape:i32)->Room{
        Room{kind,links,shape,depth,cleared:!matches!(kind,1|4),visited:false,loot:false,hidden:false,offers:[0,1,2],offer_rarity:[0,0,0],bought:0}
    }
    pub(super) fn tutorial_new_impl1214(&mut self,hero:i32){
        self.tutorial1214=Tutorial1214{active:true,stage:0,attempt:1,..Tutorial1214::default()};
        self.tutorial_setup1214(hero.clamp(0,4));
    }
    pub(super) fn tutorial_retry_impl1214(&mut self)->bool{
        if !self.tutorial1214.active{return false;}
        self.tutorial1214.attempt+=1;let hero=self.hero;
        self.tutorial_setup1214(hero);true
    }
    pub(super) fn tutorial_advance_impl1214(&mut self)->bool{
        let t=&self.tutorial1214;
        if !t.active||t.flags&REQUIRED1214[t.stage.min(10)]!=REQUIRED1214[t.stage.min(10)]||self.dead{return false;}
        if t.stage>=10{self.tutorial1214.finished=true;return true;}
        self.tutorial1214.stage+=1;self.tutorial1214.attempt=1;
        let hero=self.hero;self.tutorial_setup1214(hero);true
    }
    fn tutorial_setup1214(&mut self,hero:i32){
        // Native reset path is used even here; only our ephemeral authored
        // map/kit replaces the random generated map, never the combat system.
        let stage=self.tutorial1214.stage;let attempt=self.tutorial1214.attempt;
        self.rush08=BossRush08::default();
        self.reset_run09(TUTORIAL_SEED1214,hero);
        self.tutorial1214=Tutorial1214{active:true,stage,attempt,..Tutorial1214::default()};
        self.order=[5,4,6,7,8,9];self.floor=0;
        self.rooms=[None;36];self.crate_broken=[0;36];self.world_floor_reset110();self.rng=Rng(0x12140077u64+stage as u64*12345);
        let id=[14,15,16,20,21,22,23,26,14,28,29][stage];
        let kind=match stage{0|1|3|4|9=>1,6=>2,7=>3,10=>4,_=>0};
        self.rooms[id]=Some(Self::tutorial_room1214(kind,if stage==9{3}else{0},if stage==8{2}else{0},0));
        if stage==8{self.rooms[15]=Some(Self::tutorial_room1214(1,1,8,0));}
        self.room=id;
        // The user operates actual equipped weapons with their normal cooldown,
        // ammo, grade, charge and damage values. Training kits are separate.
        self.weapon=match stage{
            0|1=>[1,-1],
            2=>[1,28],
            3=>[0,16],
            4=>[[16,-1],[2,-1],[5,-1],[3,-1],[4,-1]][hero as usize],
            8|9=>[1,16],
            10=>[9,16],
            _=>[1,-1],
        };
        self.rarity=match stage{3=>[0,2],8|9|10=>[2,2],2=>[0,2],_=>[0,0]};
        self.slot=0;self.reset_combat03();
        self.enter03(id,None);
        self.crates.clear();self.hazards03.clear();self.bullets.clear();self.drops.clear();self.trap_clock03=99.;
        self.max_hp=if stage>=8{12.}else if hero==3{8.}else{6.};
        self.hp=self.max_hp;self.armor=3.;self.energy=100.;self.coins=0;
        self.p=if matches!(stage,0..=4|8){Vector2::new(175.,188.)}else{CENTER};
        if stage<=4&&stage!=2{
            // A stationary real native actor lets the user learn at their
            // pace. Damage, attacks and collision still run the real paths.
            self.enemies.clear();self.reset_room_tactics112();
            let at=if stage==3{Vector2::new(415.,188.)}else{Vector2::new(425.,188.)};
            let mut e=self.make_enemy03(at,2,false,false);e.hp=180.;e.max=e.hp;e.cool=999.;
            self.tutorial1214.target=e.z;self.enemies.push(e);self.wave=1;self.waves=1;self.unlocked=false;
            if let Some(r)=self.rooms[self.room].as_mut(){r.cleared=false;}
        }
        match stage{
            1=>{self.mag[0]=(self.mag[0]-2).max(0);self.ammo=self.mag[0];self.tutorial1214.shot_at=self.t+0.9;},
            2=>{
                self.ground_token124=1;
                self.ground_weapons124.push(weapon_swap124::GroundWeapon124{token:1,room:self.room,branch:false,p:[410.,210.],weapon:weapon_swap124::WeaponSnapshot124::fresh(6,0,6)});
            },
            3=>{self.tutorial1214.shot_at=self.t+0.9;},
            4=>{self.ult_charge07=100.;},
            5=>{
                self.hp=(self.max_hp-2.).max(1.);self.energy=38.;
                self.push_drop129(Vector2::new(232.,160.),0);
                self.push_drop129(Vector2::new(320.,245.),1);
                self.push_drop129(Vector2::new(410.,160.),2);
            },
            6=>{self.p=Vector2::new(320.,245.);self.hp=(self.max_hp-2.).max(1.);},
            7=>{self.p=Vector2::new(320.,250.);self.coins=15;self.hp=(self.max_hp-2.).max(1.);self.energy=60.;},
            9=>{self.waves=1;},
            10=>{
                // Real two-phase boss and native portal. Only training HP
                // is shortened; attacks and phase threshold are unchanged.
                for e in &mut self.enemies{if e.boss{e.max=100.;e.hp=e.max;}}
                self.ult_charge07=100.;self.p=Vector2::new(320.,290.);
            },
            _=>{},
        }
    }
    pub(super) fn tutorial_stationary1214(&self,e:&Enemy)->bool{
        self.tutorial1214.active&&self.tutorial1214.stage<=4&&e.z==self.tutorial1214.target
    }
    pub(super) fn tutorial_before1214(&self)->TutorialBefore1214{
        TutorialBefore1214{p:self.p,mag:self.mag[self.slot],reload:self.reload,skill:self.skill_cd,roll:self.dash_time,
            pickup:self.pickup_token129,room:self.room}
    }
    pub(super) fn tutorial_tick1214(&mut self){
        if !self.tutorial1214.active{return;}
        let stage=self.tutorial1214.stage;
        if (stage==1||stage==3)&&self.t>=self.tutorial1214.shot_at&&!self.dead{
            self.tutorial1214.shot_at=self.t+1.05;
            // Real hostile projectiles with readable, predictable speed and
            // actual collision. Normal blade destroys; rare blade reflects.
            let at=self.enemies.iter().find(|e|e.z==self.tutorial1214.target&&e.hp>0.).map_or(Vector2::new(415.,188.),|e|e.p);
            let d=at.direction_to(self.p);
            if d.length()>0.1{self.bullet(at+d*9.,d,136.,0.55,true,22);}
        }
        // Controlled replenishment keeps learning possible if a user fires
        // every training shot into a wall. It never credits a task.
        if stage<=4&&self.energy<12.{self.energy=65.;}
        if stage<=4&&self.mag[self.slot]<=0&&self.reserve110[self.slot]==0{self.reserve110[self.slot]=self.reserve_cap110[self.slot].max(4);}
        if stage<=4&&stage!=2&&self.enemies.is_empty()&&(self.tutorial1214.flags&REQUIRED1214[stage]!=REQUIRED1214[stage]){
            let at=Vector2::new(425.,188.);let mut e=self.make_enemy03(at,2,false,false);e.hp=180.;e.max=e.hp;e.cool=999.;
            self.tutorial1214.target=e.z;self.enemies.push(e);self.unlocked=false;
            if let Some(r)=self.rooms[self.room].as_mut(){r.cleared=false;}
        }
    }
    pub(super) fn tutorial_after1214(&mut self,before:TutorialBefore1214){
        if !self.tutorial1214.active{return;}
        let stage=self.tutorial1214.stage;
        match stage{
            0=>{self.tutorial1214.travel+=self.p.distance_to(before.p).min(10.);
                if self.tutorial1214.travel>=65.{self.tutorial_mark1214(1);}},
            1=>{if before.roll<=0.&&self.dash_time>0.{self.tutorial_mark1214(1);}
                if before.reload>0.&&self.reload<=0.&&self.mag[self.slot]>before.mag{self.tutorial_mark1214(2);}},
            4=>{if self.skill_cd>before.skill+0.01{self.tutorial_mark1214(1);}},
            5=>{
                // Only actual collected pickup events are counted, distinct
                // from a spawn, nearby marker, magnetic movement or UI.
                let mut flags=0;
                for e in self.pickup_events129.iter().filter(|e|e.k>=0&&e.k<=2){flags|=1u32<<e.k;}
                self.tutorial_mark1214(flags);
            },
            8=>{if self.room==15&&self.unlocked&&self.rooms[15].is_some_and(|r|r.cleared){self.tutorial_mark1214(2);}},
            10=>{if self.rooms[self.room].is_some_and(|r|r.kind==4&&r.cleared)&&self.unlocked{self.tutorial_mark1214(1);}},
            _=>{},
        }
        let _=(before.pickup,before.room);
    }
    pub(super) fn tutorial_damage1214(&mut self,id:u32,dealt:f32){
        if self.tutorial1214.active&&self.tutorial1214.stage==0&&id==self.tutorial1214.target&&dealt>0.{self.tutorial_mark1214(2);}
    }
    pub(super) fn tutorial_charge1214(&mut self,power:f32){
        if self.tutorial1214.active&&self.tutorial1214.stage==2&&power>=0.40{self.tutorial_mark1214(2);}
    }
    pub(super) fn tutorial_combo1214(&mut self,stage:u8){
        if self.tutorial1214.active&&self.tutorial1214.stage==3&&stage==2{self.tutorial_mark1214(1);}
    }
    pub(super) fn tutorial_guard1214(&mut self,reflect:bool){
        if self.tutorial1214.active&&self.tutorial1214.stage==3{self.tutorial_mark1214(if reflect{4}else{2});}
    }
    pub(super) fn tutorial_swap1214(&mut self,before:usize){
        if self.tutorial1214.active&&self.tutorial1214.stage==2&&before!=self.slot{self.tutorial_mark1214(1);}
    }
        pub(super) fn tutorial_pick_weapon1214(&mut self,accepted:bool){
        if self.tutorial1214.active&&self.tutorial1214.stage==2&&accepted{self.tutorial_mark1214(4);}
    }
    pub(super) fn tutorial_ultimate1214(&mut self,accepted:bool){
        if self.tutorial1214.active&&self.tutorial1214.stage==4&&accepted{self.tutorial_mark1214(2);}
    }
    pub(super) fn tutorial_map1214(&mut self){
        if self.tutorial1214.active&&self.tutorial1214.stage==8{self.tutorial_mark1214(4);}
    }
    pub(super) fn tutorial_enter1214(&mut self){
        if self.tutorial1214.active&&self.tutorial1214.stage==8&&self.room==15{
            self.tutorial_mark1214(1);self.waves=2;self.trap_clock03=30.;
        }
    }
    pub(super) fn tutorial_interact_done1214(&mut self){
        if !self.tutorial1214.active{return;}
        let r=self.rooms[self.room];
        if self.tutorial1214.stage==6&&r.is_some_and(|r|r.kind==2&&r.loot){self.tutorial_mark1214(1);}
        if self.tutorial1214.stage==7&&r.is_some_and(|r|matches!(r.kind,3|5|7)&&r.bought!=0){self.tutorial_mark1214(1);}
    }
    pub(super) fn tutorial_interact_portal1214(&mut self,choice:i32)->bool{
        if self.tutorial1214.active&&self.tutorial1214.stage==10&&choice==0&&self.unlocked&&
            self.rooms[self.room].is_some_and(|r|r.kind==4&&r.cleared)&&self.p.distance_to(CENTER)<=58.{
            self.tutorial_mark1214(3);self.tutorial1214.finished=true;return true;
        }
        false
    }
    pub(super) fn tutorial_miniboss_dead1214(&mut self,k:i32){
        if self.tutorial1214.active&&self.tutorial1214.stage==9&&miniboss_kind1214(k){self.tutorial_mark1214(1);}
    }
}
