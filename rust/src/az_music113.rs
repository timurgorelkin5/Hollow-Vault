// 0.11.3 original Azathoth-only living ensemble and native boss facing.
// Musicians are real, killable Enemy actors with stable IDs. They have no
// physical contact damage or fake rectangular hit zones. All damaging waves
// use the same authoritative hazard collision/physics as other attacks.
const FLUTE113:i32=7;
const DRUM113:i32=8;
const ENSEMBLE_I113:i32=1140;
const ENSEMBLE_II113:i32=1141;
const FLUTE_WAVE113:i32=65;
const FLUTE_SWEEP113:i32=66;
const DRUM_RING113:i32=67;
const DRUM_DOUBLE113:i32=68;
fn music_role113(e:Enemy)->i32{if !e.boss&&e.phase==FLUTE113{1}else if !e.boss&&e.phase==DRUM113{2}else{0}}
fn music_hazard113(k:i32)->bool{(FLUTE_WAVE113..=DRUM_DOUBLE113).contains(&k)}
#[derive(Clone,Copy)]
struct MusicActor113{
    z:u32,role:i32,slot:u8,stage:i32,left:f32,total:f32,aim:Vector2,escape:Vector2,
    target:Vector2,serial:u32,phase:i32,p:Vector2,max:f32,flash:f32,
}
#[derive(Clone,Copy)]
struct MusicRetire113{actor:MusicActor113,left:f32,total:f32}
pub(super) struct AzMusic113{
    owner:u32,phase:i32,spawned:u8,spawn_at:f32,next_at:f32,role_next:i32,serial:u32,
    actors:Vec<MusicActor113>,retired:Vec<MusicRetire113>,
    ensemble_stage:i32,ensemble_left:f32,ensemble_total:f32,ensemble_age:f32,
    ensemble_cue:u8,ensemble_cues:u8,ensemble_serial:u32,escape:Vector2,
}
impl Default for AzMusic113{
    fn default()->Self{Self{owner:0,phase:-1,spawned:0,spawn_at:0.,next_at:0.,role_next:1,serial:0,
        actors:Vec::with_capacity(4),retired:Vec::with_capacity(4),ensemble_stage:0,ensemble_left:0.,
        ensemble_total:0.,ensemble_age:0.,ensemble_cue:0,ensemble_cues:0,ensemble_serial:0,escape:CENTER}}
}
#[derive(Clone,Copy)]
pub(super) struct BossFacing113{z:u32,last:Vector2,dir:i32,vector:Vector2,moving:bool,speed:f32,phase:i32}
impl Default for BossFacing113{
    fn default()->Self{Self{z:0,last:CENTER,dir:4,vector:Vector2::LEFT,moving:false,speed:0.,phase:0}}
}
impl VaultCore{
    fn music_scope113(&self)->bool{
        self.biome03()==9&&self.rooms[self.room].is_some_and(|r|r.kind==4)
    }
    fn reset_music113(&mut self){self.az_music113=AzMusic113::default();self.boss_facing113=BossFacing113::default();}
    fn music_mask113(phase:i32)->u8{if phase==0{3}else{12}}
    fn music_living113(&self)->usize{self.enemies.iter().filter(|e|e.hp>0.&&music_role113(**e)>0).count()}
    fn music_eligible113(&self,code:i32,phase:i32)->bool{
        if !matches!(code,1003|ENSEMBLE_I113|ENSEMBLE_II113)||!self.music_scope113(){return true;}
        let mask=Self::music_mask113(phase);
        self.music_living113()>0||self.az_music113.spawned&mask!=mask
    }
    fn music_blocks_boss113(&self)->bool{
        if !self.music_scope113()||self.az_music113.ensemble_stage>0{return false;}
        // A solo has a short committed musical beat. Allow the next boss
        // windup during recovery, not on the same damaging onset.
        self.az_music113.actors.iter().any(|a|a.stage==2||(a.stage==3&&a.left>a.total-0.42))
    }
    fn music_spawn_site113(&self,boss:Enemy,slot:u8)->Option<Vector2>{
        let side=if matches!(slot,0|3){-1.}else{1.};
        let wanted=Vector2::new(if side<0.{94.}else{546.},if slot==0||slot==2{116.}else{258.});
        let mut best=None;let mut best_score=-1e30;
        // Native clear anchors, not a random spawn beneath the gigantic body.
        // Also avoid the hero's approach and other actual musicians.
        for iy in 0..7{for ix in 0..15{
            let q=Vector2::new(67.+ix as f32*36.,88.+iy as f32*32.);
            let dx=(q.x-boss.p.x).abs();let dy=(q.y-boss.p.y).abs();
            if dx<113.&&dy<82.||q.distance_to(boss.p)<self.boss_radius04()+47.||!self.free_spawn03(q,10.,72.){continue;}
            if self.enemies.iter().any(|e|e.hp>0.&&music_role113(*e)>0&&e.p.distance_to(q)<38.){continue;}
            let score=-q.distance_to(wanted)+q.distance_to(self.p)*0.07;
            if score>best_score{best=Some(q);best_score=score;}
        }}
        best
    }
    fn summon_music113(&mut self,boss:Enemy){
        let mask=Self::music_mask113(boss.phase);
        for slot in 0..4u8{
            let bit=1u8<<slot;
            if mask&bit==0||self.az_music113.spawned&bit!=0||self.music_living113()>=4{continue;}
            let Some(p)=self.music_spawn_site113(boss,slot)else{continue;};
            let role=if slot%2==0{1}else{2};let floor=self.level03();
            let mut e=self.make_enemy03(p,if role==1{0}else{1},false,true);
            e.phase=if role==1{FLUTE113}else{DRUM113};
            e.hp=(if role==1{12.+floor*0.9}else{14.+floor*1.1})+if boss.phase>0{2.}else{0.};e.max=e.hp;
            e.cool=0.9;e.wind=0.;e.motion=0.;e.anchor=p;e.aim=p.direction_to(self.p);e.attack=-1;
            let stage=MusicActor113{z:e.z,role,slot,stage:1,left:0.65,total:0.65,aim:e.aim,escape:self.p,
                target:p,serial:0,phase:boss.phase,p,max:e.max,flash:0.};
            self.enemies.push(e);self.az_music113.actors.push(stage);self.az_music113.spawned|=bit;
        }
        // Spawn retry is bounded by the phase's remaining distinct slots;
        // nobody is revived after a real kill, so no farming or softlock.
        self.az_music113.spawn_at=if self.az_music113.spawned&mask==mask{f32::INFINITY}else{self.t+0.54};
    }
    fn music_summon_cue113(&mut self,warn:f32){
        if !self.music_scope113(){return;}
        let mask=Self::music_mask113(self.az_music113.phase.max(0));
        if self.az_music113.spawned&mask!=mask{self.az_music113.spawn_at=self.t+warn;}
        else{self.az_music113.next_at=self.az_music113.next_at.min(self.t+warn+0.12);}
    }
    fn music_target113(&self,boss:Enemy,m:MusicActor113,e:Enemy)->Vector2{
        let side=if matches!(m.slot,0|3){-1.}else{1.};let top=matches!(m.slot,0|2);
        let margin=if m.role==1{157.}else{142.};
        let mut target=Vector2::new((boss.p.x+side*margin).clamp(72.,568.),if top{112.}else{266.});
        let d=self.p-e.p;let dist=d.length();
        // Flute drifts laterally toward firing angles; drums take wide
        // lower-frequency steps to keep an actual sound ring within reach.
        if dist>if m.role==1{218.}else{150.}{target=target.lerp(self.p-d.normalized_or_zero()*if m.role==1{132.}else{98.},0.38);}
        if dist<52.{target=e.p-d.normalized_or_zero()*47.;}
        target=field102(target,14.);
        if target.distance_to(boss.p)<self.boss_radius04()+32.{target=Vector2::new((boss.p.x+side*151.).clamp(71.,569.),if top{104.}else{272.});}
        target
    }
    fn ensure_music_phase113(&mut self,boss:Enemy){
        if self.az_music113.owner!=boss.z{self.az_music113=AzMusic113::default();self.az_music113.owner=boss.z;}
        if self.az_music113.phase==boss.phase{return;}
        self.az_music113.phase=boss.phase;self.az_music113.spawn_at=self.t+if boss.phase==0{0.72}else{0.62};
        self.az_music113.next_at=self.t+1.50;self.az_music113.ensemble_stage=0;self.az_music113.ensemble_left=0.;
        // Phase transition keeps every surviving musician's real HP; no
        // pre-phase cast or active sonic collision leaks into the new stage.
        self.hazards03.retain(|h|!music_hazard113(h.kind));
        for m in &mut self.az_music113.actors{
            m.phase=boss.phase;m.serial=m.serial.wrapping_add(1).max(1);
            if m.stage!=1{m.stage=4;m.left=0.72;m.total=0.72;}
        }
    }
    fn music_begin_cast113(&mut self,z:u32,boss:Enemy,ensemble:bool,escape:Vector2)->bool{
        let Some(i)=self.az_music113.actors.iter().position(|m|m.z==z)else{return false;};
        let Some(e)=self.enemies.iter().find(|e|e.z==z&&e.hp>0.).copied()else{return false;};
        let m=self.az_music113.actors[i];
        if matches!(m.stage,2|3|5)||m.stage==1&&m.left>0.16{return false;}
        let phase=boss.phase;let wind=match (m.role,phase,ensemble){
            (1,0,false)=>0.76,(1,_,false)=>0.68,(2,0,false)=>0.88,(2,_,false)=>0.79,
            (1,_,true)=>0.58,(_,_,true)=>0.67,_=>0.78};
        let aim=if ensemble{e.p.direction_to(escape)}else{e.p.direction_to(self.p)};
        let aim=if aim.length()>0.1{aim}else{Vector2::RIGHT};
        let p=&mut self.az_music113.actors[i];p.stage=2;p.left=wind;p.total=wind;p.aim=aim;p.escape=escape;p.phase=phase;
        p.serial=self.az_music113.serial.wrapping_add(1).max(1);self.az_music113.serial=p.serial;true
    }
    fn music_cast113(&mut self,e:Enemy,m:MusicActor113){
        let owner=e.z;let a=m.aim;let o=self.cap_end03(e.p,a,11.,2.);let side=perp03(a);
        let phase=m.phase;let damage=if phase==0{0.73}else{0.86};
        let active=if phase==0{1.22}else{1.34};
        if m.role==1&&phase==0{
            // Two traveling sonic crests, a genuine open corridor between
            // their inner ends, rather than a full-width unavoidable wave.
            let center=field102(o+a*15.,8.);
            for k in [-1.,1.]{
                let from=field102(center+side*k*28.,6.);let end=field102(center+side*k*68.,6.);
                if from.distance_to(end)<10.{continue;}
                let mut h=Hazard03::new(FLUTE_WAVE113,1,from,end,5.5,0.,0.,1.18,damage,owner);
                h.velocity=a*94.;
                if h.contains(self.p){continue;} // no damaging onset on a close player
                self.put_hazard03(h);
            }
        }else if m.role==1{
            // The flute coherently sweeps two finite rays AWAY from the
            // reserved direction, widening rather than closing its gap.
            for k in [-1.,1.]{
                let angle=a.angle()+k*0.63;let q=finite_end102(o,unit03(angle),158.);
                let mut h=Hazard03::new(FLUTE_SWEEP113,1,o,q,4.7,0.,0.,1.16,damage,owner);
                h.orbit=o;h.orbit_r=158.;h.angle=angle;h.omega=k*0.43;
                if h.contains(self.p){continue;}
                self.put_hazard03(h);
            }
        }else{
            // Actual radial thickness plus a nondamaging angular wedge. The
            // exact same world-space gap is supplied in the renderer packet.
            let escape=e.p.direction_to(m.escape);let gap=if escape.length()>0.1{escape}else{a};
            let count=if phase==0{1}else{2};
            for j in 0..count{
                let kind=if phase==0{DRUM_RING113}else{DRUM_DOUBLE113};
                let mut h=Hazard03::new(kind,2,e.p,e.p,16.+j as f32*3.,5.3+j as f32*0.3,
                    j as f32*0.38,active,damage,owner);
                h.expand=if phase==0{88.}else{94.+j as f32*9.};
                h.emit_dir102=gap;h.chord102=if phase==0{0.62}else{0.56};
                if j==0&&h.contains(self.p){continue;}
                self.put_hazard03(h);
            }
        }
    }
    fn prepare_ensemble113(&mut self,e:&mut Enemy,code:i32,aim:Vector2){
        self.ensure_music_phase113(*e);
        let p=e.phase;
        let wind=(0.98*self.time_factor03()).max(if p==0{0.80}else{0.75});
        let gap=self.escape112(*e,aim);
        let m=&mut self.az_music113;m.ensemble_stage=1;m.ensemble_left=wind;m.ensemble_total=wind;m.ensemble_age=0.;
        m.ensemble_cue=0;m.ensemble_cues=if p==0{2}else{4};m.ensemble_serial=m.ensemble_serial.wrapping_add(1).max(1);m.escape=gap;
        e.attack=code;e.wind=wind;e.aim=aim;e.anchor=self.p;
        // If a musician was due to enter, make the actual entrance early
        // enough to be visible before the performance. Never silently revive.
        let mask=Self::music_mask113(p);
        if m.spawned&mask!=mask{m.spawn_at=m.spawn_at.min(self.t+0.18);}
    }
    fn finish_ensemble113(&mut self,e:&mut Enemy)->bool{
        if !matches!(e.attack,ENSEMBLE_I113|ENSEMBLE_II113){return false;}
        let m=&mut self.az_music113;
        if m.owner!=e.z||m.phase!=e.phase{e.attack=-1;e.wind=0.;e.cool=0.72;return true;}
        let total=if e.phase==0{2.85}else{3.62};
        m.ensemble_stage=2;m.ensemble_age=0.;m.ensemble_total=total;m.ensemble_left=total;m.ensemble_cue=0;
        e.attack=-1;e.wind=0.;e.cool=total+0.53;true
    }
    fn update_ensemble113(&mut self,boss:Enemy,d:f32){
        let m=self.az_music113.ensemble_stage;
        if m==1{self.az_music113.ensemble_left=boss.wind.max(0.);return;}
        if m!=2{return;}
        let t=self.az_music113.ensemble_age+d;self.az_music113.ensemble_age=t;
        self.az_music113.ensemble_left=(self.az_music113.ensemble_total-t).max(0.);
        let cues=if boss.phase==0{[0.10,0.82,99.,99.]}else{[0.10,0.40,1.10,1.40]};
        let i=self.az_music113.ensemble_cue as usize;
        if i<self.az_music113.ensemble_cues as usize&&t>=cues[i]{
            let role=if i%2==0{1}else{2};let rank=i/2;
            let mut ids:Vec<(u8,u32)>=self.az_music113.actors.iter().filter(|m|m.role==role&&self.enemies.iter().any(|e|e.z==m.z&&e.hp>0.)).map(|m|(m.slot,m.z)).collect();
            ids.sort_unstable_by_key(|m|m.0);
            if let Some((_,z))=ids.get(rank).copied(){let _=self.music_begin_cast113(z,boss,true,self.az_music113.escape);}
            self.az_music113.ensemble_cue+=1;
        }
        if self.az_music113.ensemble_left<=0.||self.music_living113()==0{
            self.az_music113.ensemble_stage=0;self.az_music113.ensemble_left=0.;self.az_music113.next_at=self.t+1.15;
        }
    }
    fn music_solo113(&mut self,boss:Enemy){
        if self.az_music113.ensemble_stage>0||self.t<self.az_music113.next_at||boss.wind>0.
            ||self.boss_phrase112.stage==1||self.boss_phrase112.stage==2||self.az_music113.actors.iter().any(|m|matches!(m.stage,2|3)){return;}
        // When prior native attacks already occupy the arena, let the
        // musician move and wait; no unavoidable pile-up of damage geometry.
        let active=self.hazards03.iter().filter(|h|h.damage>0.&&h.warning<=0.&&h.active>0.28).count();
        let nearby=self.bullets.iter().filter(|b|b.hostile&&b.life>0.&&b.p.distance_to(self.p)<140.).count();
        if active>5||nearby>20{self.az_music113.next_at=self.t+0.23;return;}
        let role=self.az_music113.role_next;
        let mut choices=vec![];
        for m in &self.az_music113.actors{
            if m.stage!=0&&m.stage!=4{continue;}
            let Some(e)=self.enemies.iter().find(|e|e.hp>0.&&e.z==m.z)else{continue;};
            let d=e.p.distance_to(self.p);
            if d>if m.role==1{258.}else{175.}{continue;}
            let score=d*0.12+if m.role==role{0.}else{70.};choices.push((score,m.z,m.role));
        }
        choices.sort_by(|a,b|a.0.total_cmp(&b.0));
        if let Some((_,z,r))=choices.first().copied(){
            let escape=self.escape112(boss,(self.p-boss.p).normalized_or_zero());
            if self.music_begin_cast113(z,boss,false,escape){self.az_music113.role_next=3-r;self.az_music113.next_at=self.t+if boss.phase==0{3.15}else{2.72};return;}
        }
        self.az_music113.next_at=self.t+0.34;
    }
    pub(super) fn tick_music113(&mut self,d:f32){
        if !self.music_scope113(){return;}
        for r in &mut self.az_music113.retired{r.left=(r.left-d).max(0.);}self.az_music113.retired.retain(|r|r.left>0.);
        let Some(boss)=self.enemies.iter().find(|e|e.boss&&e.hp>0.).copied()else{return;};
        if self.dead||self.win{return;}
        self.ensure_music_phase113(boss);
        if self.t>=self.az_music113.spawn_at{self.summon_music113(boss);}
        let count=self.az_music113.actors.len();
        for i in 0..count{
            let mut m=self.az_music113.actors[i];let Some(idx)=self.enemies.iter().position(|e|e.z==m.z&&e.hp>0.)else{continue;};let mut e=self.enemies[idx];
            m.left=(m.left-d).max(0.);e.flash=(e.flash-d).max(0.);let slow=e.slow>0.;e.slow=(e.slow-d).max(0.);
            if matches!(m.stage,0|1|4){
                let target=self.music_target113(boss,m,e);m.target=target;
                let speed=(if m.role==1{29.}else{21.})+m.phase as f32*5.;
                let mut v=(target-e.p).normalized_or_zero();
                let from_boss=e.p-boss.p;let bd=from_boss.length();let safe_body=self.boss_radius04()+42.;
                if bd>0.1&&bd<safe_body{v+=from_boss/bd*(1.-bd/safe_body)*1.25;}
                for a in &self.enemies{if a.z!=e.z&&a.hp>0.&&music_role113(*a)>0{
                    let q=e.p-a.p;let dl=q.length();if dl>0.1&&dl<32.{v+=q/dl*(1.-dl/32.)*0.72;}
                }}
                let dl=target.distance_to(e.p);
                if dl>4.&&v.length()>0.01{let wanted=v.normalized_or_zero()*(speed*d*if slow{0.57}else{1.}).min(dl);e.p=self.steer03(e.p,wanted,8.,e.z);}
                if self.p.distance_to(e.p)>0.1{m.aim=e.p.direction_to(self.p);}
            }
            if m.left<=0.{match m.stage{
                1|4=>{m.stage=0;m.total=0.;},
                2=>{self.music_cast113(e,m);m.stage=3;m.total=if m.role==1{1.18}else if m.phase==0{1.22}else{1.72};m.left=m.total;},
                3=>{m.stage=4;m.total=if m.role==1{0.62}else{0.77};m.left=m.total;},_=>{}
            }}
            m.p=e.p;m.max=e.max;m.flash=e.flash;e.aim=m.aim;e.motion=0.;e.wind=if m.stage==2{m.left}else{0.};
            e.attack=if m.stage==2||m.stage==3{if m.role==1{if m.phase==0{65}else{66}}else if m.phase==0{67}else{68}}else{-1};
            e.cool=m.left;self.enemies[idx]=e;self.az_music113.actors[i]=m;
        }
        self.update_ensemble113(boss,d);self.music_solo113(boss);
    }
    pub(super) fn prune_music113(&mut self){
        if !self.music_scope113(){return;}
        let boss_alive=self.enemies.iter().any(|e|e.boss&&e.hp>0.);
        let dismiss=!boss_alive||self.dead||self.win;
        // Snapshot noncollidable fading visuals before ordinary Native Enemy
        // removal; actual musician kills still retain existing native loot.
        let mut n=0;
        while n<self.az_music113.actors.len(){
            let mut m=self.az_music113.actors[n];
            let current=self.enemies.iter().find(|e|e.z==m.z).copied();
            if dismiss||current.is_none_or(|e|e.hp<=0.){
                if let Some(e)=current{m.p=e.p;m.max=e.max;m.flash=e.flash;}
                m.stage=5;m.left=0.50;m.total=0.50;
                self.az_music113.retired.push(MusicRetire113{actor:m,left:0.50,total:0.50});
                self.hazards03.retain(|h|h.owner!=m.z||!music_hazard113(h.kind));
                self.az_music113.actors.swap_remove(n);
            }else{n+=1;}
        }
        if dismiss{
            // Alive musicians disappear with their master; they don't block
            // the portal or generate free kills. Truly slain actors still go
            // through the game's normal defeated/drop path exactly once.
            self.enemies.retain(|e|music_role113(*e)==0||e.hp<=0.);
            self.hazards03.retain(|h|!music_hazard113(h.kind));
            self.az_music113.ensemble_stage=0;self.az_music113.ensemble_left=0.;self.az_music113.spawn_at=f32::INFINITY;
        }
    }
    pub(super) fn az_music_data113_impl(&self)->PackedFloat32Array{
        if !self.music_scope113(){return PackedFloat32Array::new();}
        let mut v=vec![];
        for m in &self.az_music113.actors{
            if let Some((i,e))=self.enemies.iter().enumerate().find(|(_,e)|e.z==m.z&&e.hp>0.){
                v.extend([i as f32,m.z as f32,m.role as f32,m.phase as f32,e.p.x,e.p.y,e.hp,e.max,
                    m.stage as f32,m.left,m.total,m.aim.x,m.aim.y,m.escape.x,m.escape.y,m.serial as f32,m.slot as f32,e.flash]);
            }
        }
        for r in &self.az_music113.retired{let m=r.actor;
            v.extend([-1.,m.z as f32,m.role as f32,m.phase as f32,m.p.x,m.p.y,0.,m.max,5.,r.left,r.total,
                m.aim.x,m.aim.y,m.escape.x,m.escape.y,m.serial as f32,m.slot as f32,m.flash]);
        }
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn az_music_hazard_data113_impl(&self)->PackedFloat32Array{
        if !self.music_scope113(){return PackedFloat32Array::new();}
        let mut v=vec![];let mut i=0;
        for h in &self.hazards03{
            if h.warning<=0.&&h.active<=0.{continue;}
            if music_hazard113(h.kind){let gap=if matches!(h.kind,67|68){h.chord102}else{0.};
                v.extend([i as f32,h.owner as f32,h.kind as f32,h.emit_dir102.x,h.emit_dir102.y,gap]);}
            i+=1;
        }
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn az_ensemble_data113_impl(&self)->PackedFloat32Array{
        if !self.music_scope113(){return PackedFloat32Array::new();}
        let m=&self.az_music113;
        PackedFloat32Array::from(&[m.owner as f32,m.phase as f32,m.ensemble_stage as f32,m.ensemble_left,m.ensemble_total,
            m.ensemble_cue as f32,m.ensemble_cues as f32,m.ensemble_serial as f32,m.escape.x,m.escape.y,self.music_living113()as f32,m.spawned as f32][..])
    }
    // Aim the real authored body at the player, even while stationary,
    // circling or retreating. Speed/moving still describe real displacement.
    pub(super) fn track_boss_facing113(&mut self,d:f32){
        let Some(e)=self.enemies.iter().find(|e|e.boss&&e.hp>0.).copied()else{self.boss_facing113=BossFacing113::default();return;};
        let aim=self.p-e.p;
        if self.boss_facing113.z!=e.z{
            let v=if aim.length_squared()>0.0001{aim.normalized()}else{Vector2::DOWN};
            let dir=((v.angle()/(TAU03/8.)).round()as i32).rem_euclid(8);
            self.boss_facing113=BossFacing113{z:e.z,last:e.p,dir,vector:v,moving:false,speed:0.,phase:e.phase};return;
        }
        let state=&mut self.boss_facing113;let delta=e.p-state.last;let dist=delta.length();state.last=e.p;state.phase=e.phase;
        state.speed=if d>0.00001{dist/d}else{0.};state.moving=dist>0.055&&state.speed>3.0;
        // Exact overlap has no facing; keep the most recent valid projection.
        if aim.length_squared()<0.0001{return;}
        let v=aim.normalized();state.vector=v;
        let a=v.angle();let center=state.dir as f32*TAU03/8.;let rel=(a-center+std::f32::consts::PI).rem_euclid(TAU03)-std::f32::consts::PI;
        if rel.abs()>0.4799655{state.dir=((a/(TAU03/8.)).round()as i32).rem_euclid(8);}
    }
    pub(super) fn boss_facing_data113_impl(&self)->PackedFloat32Array{
        let a=self.boss_facing113;
        if let Some(i)=self.enemies.iter().position(|e|e.boss&&e.hp>0.&&e.z==a.z){
            return PackedFloat32Array::from(&[i as f32,a.z as f32,a.dir as f32,a.vector.x,a.vector.y,a.moving as i32 as f32,a.speed,a.phase as f32][..]);
        }
        // First spawn frame: already facing player before the simulation tick.
        if let Some((i,e))=self.enemies.iter().enumerate().find(|(_,e)|e.boss&&e.hp>0.){
            let aim=self.p-e.p;
            let v=if aim.length_squared()>0.0001{aim.normalized()}else{Vector2::DOWN};
            let dir=((v.angle()/(TAU03/8.)).round()as i32).rem_euclid(8) as f32;
            return PackedFloat32Array::from(&[i as f32,e.z as f32,dir,v.x,v.y,0.,0.,e.phase as f32][..]);
        }
        PackedFloat32Array::new()
    }
}
