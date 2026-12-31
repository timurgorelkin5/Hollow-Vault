// Included in enemies04.rs. Campaign ordinary-room tactics only.
// Original art/attack IDs, enemy HP, collision and specialist roles unchanged.
const ROLE_PRESS112:i32=1;
const ROLE_FLANK112:i32=2;
const ROLE_MARK112:i32=3;
const ROLE_SUPPORT112:i32=4;
#[derive(Clone,Copy)]
struct ActorTactic112{
    z:u32,role:i32,side:f32,angle:f32,target:Vector2,commits:u32,last:f32,
    los:bool,reposition:bool,
}
#[derive(Clone,Copy)]
struct PendingRay112{
    z:u32,left:f32,dir:Vector2,speed:f32,damage:f32,variant:i32,
}
pub(super) struct RoomTactics112{
    mode:i32,wave:i32,serial:u32,actors:Vec<ActorTactic112>,rays:Vec<PendingRay112>,
    next_at:f32,plan_left:f32,intermission:f32,holding:bool,preferred:u32,
    commits:u32,denied:u32,peak_wind:i32,repositions:u32,streak:i32,last_z:u32,last_player:Vector2,
}
impl Default for RoomTactics112{
    fn default()->Self{Self{mode:0,wave:0,serial:0,actors:Vec::with_capacity(24),rays:Vec::with_capacity(36),
        next_at:0.,plan_left:0.,intermission:0.,holding:false,preferred:0,commits:0,denied:0,peak_wind:0,
        repositions:0,streak:0,last_z:0,last_player:Vector2::ZERO}}
}
fn mixroom112(mut h:u64)->u64{
    h=h.wrapping_add(0x9E3779B97F4A7C15);h=(h^(h>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
    h=(h^(h>>27)).wrapping_mul(0x94D049BB133111EB);h^(h>>31)
}
impl VaultCore{
    fn room_scope112(&self)->bool{
        !self.rush08.active()&&!self.dead&&!self.win&&self.corridor_dir<0&&
        self.rooms[self.room].is_some_and(|r|r.kind==1)&&!self.world_mimic_in_progress112()
    }
    fn room_mode112(&self)->i32{
        if !self.room_scope112(){return 0;}
        let shape=self.rooms[self.room].unwrap().shape;
        let profile=crate::risk110::profile110(shape);
        if profile>0{profile}else{1+(mixroom112((self.seed as u64)^((self.room as u64+1)*131_879)^((self.wave as u64)*329_171))%4)as i32}
    }
    fn role_for112(&self,k:i32,phase:i32)->i32{
        if phase>0{return ROLE_SUPPORT112;}
        let role=[
            [ROLE_PRESS112,ROLE_FLANK112,ROLE_MARK112], // bones
            [ROLE_PRESS112,ROLE_FLANK112,ROLE_MARK112], // roots, moth, puff
            [ROLE_PRESS112,ROLE_FLANK112,ROLE_MARK112], // forge
            [ROLE_MARK112,ROLE_FLANK112,ROLE_MARK112], // void
            [ROLE_PRESS112,ROLE_FLANK112,ROLE_MARK112], // R'lyeh
            [ROLE_MARK112,ROLE_FLANK112,ROLE_MARK112], // tomb
            [ROLE_MARK112,ROLE_MARK112,ROLE_FLANK112], // observatory
            [ROLE_PRESS112,ROLE_MARK112,ROLE_FLANK112], // grove
            [ROLE_PRESS112,ROLE_FLANK112,ROLE_MARK112], // ooze
            [ROLE_MARK112,ROLE_MARK112,ROLE_PRESS112], // chaos
        ];
        role[self.biome03().clamp(0,9)as usize][k.clamp(0,2)as usize]
    }
    pub(super) fn reset_room_tactics112(&mut self){self.room112=RoomTactics112::default();}
    pub(super) fn room_wave_started112(&mut self){
        if !self.room_scope112(){self.reset_room_tactics112();return;}
        let mode=self.room_mode112();let serial=self.room112.serial.wrapping_add(1);
        // Keep cumulative in-room counters across real waves, clear only the
        // old actors, pending projectiles and previous actor-specific slots.
        let commits=self.room112.commits;let denied=self.room112.denied;
        let repositions=self.room112.repositions;let peak=self.room112.peak_wind;
        self.room112=RoomTactics112{mode,wave:self.wave,serial,commits,denied,repositions,peak_wind:peak,
            next_at:self.t+0.38,plan_left:0.,last_player:self.p,..RoomTactics112::default()};
        self.room_update_plans112();
    }
    pub(super) fn room_profile_archetype112(&self,default_k:i32,profile:i32,i:usize)->i32{
        if !self.room_scope112(){return default_k;}
        let wanted=if profile==3&&i%3!=0{ROLE_MARK112}else if profile==1{
            match i%3{0=>ROLE_PRESS112,1=>ROLE_FLANK112,_=>ROLE_MARK112}
        }else{return default_k;};
        let choices:Vec<i32>=(0..3).filter(|k|self.role_for112(*k,0)==wanted).collect();
        if choices.is_empty(){default_k}else{choices[(i+self.wave as usize+self.room)%choices.len()]}
    }
    pub(super) fn room_spawn112(&mut self,k:i32,i:usize,count:usize,gap:f32)->Option<Vector2>{
        if !self.room_scope112(){return self.choose_spawn03(10.,gap);}
        let mode=self.room_mode112();
        let role=self.role_for112(k,0);
        let mut inward=(CENTER-self.p).normalized_or_zero();
        if inward.length_squared()<0.01{inward=unit03((self.room as f32)*0.71+self.wave as f32);}
        let side=perp03(inward);
        let sign=if (i+self.wave as usize+self.room)%2==0{1.}else{-1.};
        let row=(i/2)as f32;
        // Body roles determine the actual entry formation. Each native room
        // profile changes progression/angles, not just mob count or palette.
        let (forward,lateral)=match mode{
            // Ambush: flanks approach through separate aisles, pressure
            // forms one front while casters hold the two distant firing lanes.
            1=>match role{ROLE_PRESS112=>(30.+row*13.,sign*(36.+row*12.)),
                ROLE_FLANK112=>(18.+row*9.,sign*(142.+row*10.)),_=>(100.+row*7.,sign*(104.+row*14.))},
            // Reinforcements alternate physical entry sides between waves.
            2=>match role{ROLE_PRESS112=>(52.+row*10.,sign*(44.+row*18.)),
                ROLE_FLANK112=>(56.,sign*(124.+row*8.)),_=>(135.-row*7.,sign*(68.+row*18.))},
            // Broad crossfire: two separated ranged nests with a central
            // pressure pair; nobody spawns directly at the player's feet.
            3=>match role{ROLE_PRESS112=>(47.+row*11.,sign*(36.+row*10.)),
                ROLE_FLANK112=>(24.,sign*(135.+row*11.)),_=>(90.+row*10.,sign*(164.+row*8.))},
            // Open halls: staggered diamond, never one converging blob.
            _=>match role{ROLE_PRESS112=>(36.+row*12.,sign*(52.+row*7.)),
                ROLE_FLANK112=>(16.+row*11.,sign*(112.+row*14.)),_=>(126.-row*9.,sign*(75.+row*9.))},
        };
        let bias=if mode==2{side*if self.wave%2==0{-24.}else{24.}}else{Vector2::ZERO};
        let desired=CENTER+inward*forward+side*lateral+bias;
        let want=Vector2::new(desired.x.clamp(65.,575.),desired.y.clamp(87.,294.));
        let phase=(mixroom112((self.seed as u64)^((self.room as u64)*177_913)^((i as u64)*919_393))%100)as f32*0.06283185;
        let mut best=None;let mut best_score=f32::MAX;
        // Try the intended cell, then a deterministic ring of physical
        // alternatives that obey real crate, wall, player and enemy spacing.
        for n in 0..31{
            let offset=if n==0{Vector2::ZERO}else{unit03(phase+n as f32*2.399963)*(11.+(n/5)as f32*12.)};
            let p=want+offset;
            if !self.free_spawn03(p,10.,gap){continue;}
            let mut score=p.distance_squared_to(want);
            if role==ROLE_MARK112&&!self.room_ray_clear112(p,self.p,&Self::obstacles03(self.shape()),false){score+=500.;}
            if score<best_score{best=Some(p);best_score=score;}
        }
        let _=count;
        best.or_else(||self.choose_spawn03(10.,gap))
    }
    fn room_ray_clear112(&self,a:Vector2,b:Vector2,obs:&[(f32,f32,f32,f32)],movement:bool)->bool{
        let d=b-a;let n=((d.length()/if movement{9.}else{6.}).ceil()as usize).max(1).min(100);
        for j in 1..n{
            let p=a+d*(j as f32/n as f32);
            let r=if movement{7.}else{1.};
            if p.x<38.+r||p.x>602.-r||p.y<65.+r||p.y>318.-r{return false;}
            if obs.iter().any(|&(x,y,w,h)|p.x>x-r&&p.x<x+w+r&&p.y>y-r&&p.y<y+h+r){return false;}
            // Uses the same actual live-cover geometry as native hit code,
            // including rectangular flipped barriers and destroyed state.
            if self.crates.iter().any(|c|c.hp>0.&&self.cover_hits110(*c,p,r)){return false;}
        }
        true
    }
    fn room_indirect_target112(&self,e:Enemy,want:Vector2,obs:&[(f32,f32,f32,f32)])->Vector2{
        if self.room_ray_clear112(e.p,want,obs,true){return want;}
        let v=(want-e.p).normalized_or_zero();if v.length_squared()<0.001{return e.p;}
        let mut best=e.p;let mut score=-1e9;
        // Navigate around physical obstacles rather than jittering at their
        // boundary. A candidate has both actual collision clearance and a
        // useful trajectory toward the long-term firing/approach position.
        for a in [0.,0.46,-0.46,0.84,-0.84,1.30,-1.30,1.78,-1.78,2.4,-2.4]{
            let q=e.p+v.rotated(a)*44.;
            if !self.valid(q,7.)||!self.room_ray_clear112(e.p,q,obs,true){continue;}
            let benefit=e.p.distance_to(want)-q.distance_to(want);
            let s=benefit+if self.room_ray_clear112(q,want,obs,true){20.}else{0.}-a.abs()*1.7;
            if s>score{score=s;best=q;}
        }
        best
    }
    fn room_update_plans112(&mut self){
        if !self.room_scope112(){return;}
        let now=self.t;let p=self.p;let mode=self.room112.mode.max(1);
        let live:Vec<Enemy>=self.enemies.iter().copied().filter(|e|!e.boss&&e.hp>0.&&!miniboss_kind1214(e.k)).collect();
        let obs=Self::obstacles03(self.shape());
        self.room112.actors.retain(|a|live.iter().any(|e|e.z==a.z));
        let initial_count=live.len().max(1);
        for (i,e) in live.iter().enumerate(){
            if self.room112.actors.iter().any(|a|a.z==e.z){continue;}
            let role=self.role_for112(e.k,e.phase);
            let side=if (e.z+self.wave as u32)&1==0{1.}else{-1.};
            let angle=(e.p-p).angle()+side*(if mode==3{0.35}else{0.18});
            self.room112.actors.push(ActorTactic112{z:e.z,role,side,angle,target:e.p,commits:0,
                last:now-1.0-i as f32/initial_count as f32,los:true,reposition:false});
        }
        let snapshot=self.room112.actors.clone();
        let mut changed=0u32;
        for (ix,a) in snapshot.iter().enumerate(){
            let Some(e)=live.iter().find(|e|e.z==a.z).copied()else{continue;};
            let los=self.room_ray_clear112(e.p,p,&obs,false);
            if a.role==ROLE_SUPPORT112{
                self.room112.actors[ix].los=los;
                continue; // existing actual elite formation/abilities stay authoritative
            }
            let radial=e.p-p;let angle=radial.angle();
            let formation=match mode{
                1=>if a.role==ROLE_FLANK112{0.92}else{0.35},
                2=>if a.role==ROLE_FLANK112{0.72}else{0.22},
                3=>if a.role==ROLE_MARK112{0.70}else{0.42},
                _=>0.50,
            };
            let mut preferred=angle+a.side*formation;
            // Each flanker or marksman tends toward its own stable angular
            // lane rather than all circling clockwise into identical positions.
            if a.role!=ROLE_PRESS112{
                let drift=(a.angle-angle+std::f32::consts::PI).rem_euclid(TAU03)-std::f32::consts::PI;
                preferred+=drift.clamp(-0.65,0.65)*0.42;
            }
            let distance=match a.role{ROLE_PRESS112=>40.,ROLE_FLANK112=>84.,_=>126.};
            let mut best=e.p;let mut best_score=-1e20;
            let angular=[0.,0.48,-0.48,0.94,-0.94,1.45,-1.45,2.05,-2.05];
            for (j,off) in angular.into_iter().enumerate(){
                for scale in [1.,0.76,1.18]{
                    let q=p+unit03(preferred+off)*(distance*scale);
                    if !self.valid(q,7.) || q.distance_to(p)<24.{continue;}
                    let direct_los=self.room_ray_clear112(q,p,&obs,false);
                    let route_clear=self.room_ray_clear112(e.p,q,&obs,true);
                    let mut score=-(q.distance_to(e.p)*0.14)-(off.abs()*7.)-(scale-1.).abs()*14.;
                    if a.role==ROLE_MARK112&&direct_los{score+=42.;}
                    if a.role==ROLE_PRESS112&&route_clear{score+=13.;}
                    if route_clear{score+=17.;}
                    // Keep the escape lane of the player meaningful and
                    // maintain separation between different ranged nests.
                    for other in &live{
                        if other.z==e.z{continue;}
                        let d=q.distance_to(other.p);
                        if d<33.{score-=(33.-d)*0.95;}
                        if a.role==ROLE_MARK112&&self.role_for112(other.k,other.phase)==ROLE_MARK112{
                            let same=(q-p).normalized_or_zero().dot((other.p-p).normalized_or_zero());
                            if same>0.91{score-=(same-0.91)*92.;}
                        }
                    }
                    // Vary selection a little but reproducibly with real
                    // wave and stable serial, no new RNG consumption.
                    score+=(mixroom112(e.z as u64^(j as u64*991)^self.room112.serial as u64)%17)as f32*0.22;
                    if score>best_score{best_score=score;best=q;}
                }
            }
            let waypoint=self.room_indirect_target112(e,best,&obs);
            let reposition=(!los&&a.role==ROLE_MARK112)||(!self.room_ray_clear112(e.p,best,&obs,true)&&waypoint.distance_to(e.p)>10.);
            if reposition&&(!a.reposition||a.target.distance_to(waypoint)>25.){changed+=1;}
            let t=&mut self.room112.actors[ix];t.target=waypoint;t.los=los;t.reposition=reposition;
        }
        self.room112.repositions=self.room112.repositions.saturating_add(changed);
        self.room112.last_player=p;self.room112.plan_left=0.25;
    }
    fn room_attack_ready112(&self,e:Enemy)->bool{
        if e.boss||miniboss_kind1214(e.k)||e.hp<=0.||e.cool>0.025||e.wind>0.||e.motion>0.{return false;}
        let dist=e.p.distance_to(self.p);
        if !self.enemy_ready03(e,dist){return false;}
        // Healer/summoner support targets follow their native specialist
        // validation. Ordinary offensive units need an actual clean angle.
        if e.phase==2||e.phase==4{return true;}
        self.room_ray_clear112(e.p,self.p,&Self::obstacles03(self.shape()),false)
    }
    fn room_wind_cap112(&self)->i32{
        let live=self.enemies.iter().filter(|e|!e.boss&&e.hp>0.).count();
        if live<=2{1}else if self.floor<4||live<6{2}else{3}
    }
    fn room_active_wind112(&self)->i32{
        self.enemies.iter().filter(|e|!e.boss&&e.hp>0.&&(e.wind>0.||e.motion>0.)).count()as i32
    }
    fn room_tick112(&mut self,d:f32){
        if !self.room_scope112()||self.unlocked{return;}
        if self.room112.mode==0{self.room_wave_started112();}
        // Delayed rays are actual projectiles from still-alive actors, never
        // ghost shots or duplicated damage. Fixed original aim throughout.
        let mut emit=Vec::new();
        for r in &mut self.room112.rays{r.left-=d;if r.left<=0.{emit.push(*r);}}
        self.room112.rays.retain(|r|r.left>0.);
        for r in emit{
            if let Some(e)=self.enemies.iter().find(|e|e.z==r.z&&e.hp>0.&&!e.boss).copied(){self.emit03(e,r.dir,r.speed,r.damage,r.variant);}
        }
        self.room112.plan_left-=d;
        if self.room112.plan_left<=0.||self.room112.last_player.distance_to(self.p)>45.{self.room_update_plans112();}
        let wind=self.room_active_wind112();self.room112.peak_wind=self.room112.peak_wind.max(wind);
        if self.t<self.room112.next_at||wind>=self.room_wind_cap112(){self.room112.preferred=0;return;}
        let mut best=0;let mut value=-1e20;
        for e in &self.enemies{
            if !self.room_attack_ready112(*e){continue;}
            let last=self.room112.actors.iter().find(|a|a.z==e.z).map(|a|a.last).unwrap_or(self.t-1.);
            let mut score=(self.t-last)*1.1-e.p.distance_to(self.p)*0.0015;
              if let Some(other)=self.enemies.iter().find(|a|a.z==self.room112.last_z) {
                  let cross=self.p.direction_to(other.p).dot(self.p.direction_to(e.p));
                  if cross<0.25 && cross> -0.94 {score+=0.68;}
              }
            if self.room112.last_z==e.z{score-=0.5;}
            // Finite fairness: waiting actors eventually get their turn.
            if score>value{best=e.z;value=score;}
        }
        self.room112.preferred=best;
    }
    fn room_steer112(&self,e:Enemy,base:(Vector2,f32))->(Vector2,f32){
        if !self.room_scope112()||e.boss||e.phase>0{return base;}
        let Some(a)=self.room112.actors.iter().find(|a|a.z==e.z)else{return base;};
        let dir=e.p.direction_to(self.p);
          let since=self.t-a.last;
          if a.commits>0 && since<1.6 && !a.reposition && e.cool>0.12 && a.role!=ROLE_PRESS112 {
              let strafe=perp03(dir)*a.side*if (e.serial+e.z)%2==0{1.}else{-1.};
              let retreat=if e.p.distance_to(self.p)<115.{0.68}else{0.13};
              return (strafe*0.88-dir*retreat,base.1*1.22);
          }
          if a.role==ROLE_PRESS112 && e.p.distance_to(self.p)>68. && !a.reposition {
              let cutoff=e.p.direction_to(self.p+self.walk114*0.32);
              return (base.0*0.35+cutoff*0.65,base.1*1.08);
          }
          let to=a.target-e.p;let dist=to.length();
        if dist<9.{return base;}
        let v=to.normalized_or_zero();let blend=if a.reposition{0.84}else if a.role==ROLE_PRESS112{0.39}else if a.role==ROLE_FLANK112{0.68}else{0.70};
        let want=base.0*(1.-blend)+v*blend;
        // Faster repositioning, NOT raw relentless movement or attack
        // damage. Actual native speed, contact, recovery still apply.
        let speed=base.1*if a.reposition{1.12}else if a.role==ROLE_FLANK112{1.06}else{1.0};
        (want,speed)
    }
    fn room_can_start112(&mut self,e:Enemy)->bool{
        if e.boss||!self.room_scope112(){return true;}
        let wind=self.room_active_wind112();
        // Preserve actual specialist support mechanics. This only governs
        // when they can start their native cast, not its power or behavior.
        if self.t<self.room112.next_at||wind>=self.room_wind_cap112()||
            (self.room112.preferred!=0&&self.room112.preferred!=e.z)||!self.room_attack_ready112(e){
            self.room112.denied=self.room112.denied.saturating_add(1);return false;
        }
        // Avoid piling another targeted hazard onto a screen already full of
        // hostile pressure. This cap never removes a damage window or attack.
        let active=self.hazards03.iter().filter(|h|h.damage>0.&&(h.warning>0.||h.active>0.)).count();
        let hostile=self.bullets.iter().filter(|b|b.hostile&&b.life>0.).count();
        if active>8+self.floor.max(0)as usize/3 || hostile>36+self.floor.max(0)as usize*3{
            self.room112.denied=self.room112.denied.saturating_add(1);return false;
        }
        self.room112.commits=self.room112.commits.saturating_add(1);self.room112.last_z=e.z;
        if let Some(a)=self.room112.actors.iter_mut().find(|a|a.z==e.z){a.commits=a.commits.saturating_add(1);a.last=self.t;}
        self.room112.streak+=1;
        let burst=if self.room112.mode==3{3}else{2};
        let gap=if self.room112.streak>=burst{self.room112.streak=0;0.42+(if self.floor<3{0.08}else{0.})}
            else{match self.room112.mode{1=>0.20,2=>0.24,3=>0.17,_=>0.22}};
        self.room112.next_at=self.t+gap;
        self.room112.preferred=0;
        self.room112.peak_wind=self.room112.peak_wind.max(wind+1);
        true
    }
    fn room_split_fan112(&mut self,e:Enemy,dir:Vector2,n:i32,step:f32,speed:f32,damage:f32,variant:i32)->bool{
        if e.boss||e.phase!=0||!self.room_scope112()||n<2||n>5||
            self.role_for112(e.k,e.phase)!=ROLE_MARK112||self.room112.rays.len()+n as usize>36{return false;}
        // Two original patterns alternate per actor: normal simultaneous
        // fan, or fixed-aim split fan. Exactly the same ray count/angles,
        // damage and speed; wider natural dodge gaps followed by a readable
        // delayed shot. No projectile spawned from a dead actor.
        if (e.serial+e.z+self.room112.mode as u32)%3==0{return false;}
        for j in 0..n{
            let a=dir.rotated((j as f32-(n-1)as f32*0.5)*step);
            let delayed=if n==2{j==1}else{j>0&&j<n-1};
            if delayed{
                let dt=if self.room112.mode==3{0.16}else{0.21};
                self.room112.rays.push(PendingRay112{z:e.z,left:dt,dir:a,speed,damage,variant});
            }else{self.emit03(e,a,speed,damage,variant);}
        }
        true
    }
    pub(super) fn room_next_wave_ready112(&mut self,d:f32)->bool{
        if !self.room_scope112(){return true;}
        if !self.room112.holding{
            self.room112.holding=true;
            self.room112.intermission=match self.room112.mode{1=>0.66,2=>0.84,3=>0.62,_=>0.72};
            self.hazards03.clear();
            // The defeated wave cannot leave invisible unavoidable damage
            // into the next formation. Player projectiles are preserved.
            self.bullets.retain(|b|!b.hostile);self.room112.rays.clear();
            return false;
        }
        self.room112.intermission=(self.room112.intermission-d).max(0.);
        if self.room112.intermission>0.{return false;}
        self.room112.holding=false;true
    }
    pub(super) fn room_tactics_data112_impl(&self)->PackedFloat32Array{
        if !self.room_scope112(){return PackedFloat32Array::new();}
        let m=&self.room112;
        PackedFloat32Array::from(&[m.mode as f32,m.wave as f32,m.serial as f32,m.commits as f32,m.denied as f32,
            self.room_wind_cap112()as f32,self.room_active_wind112()as f32,m.rays.len()as f32,
            (m.next_at-self.t).max(0.),m.intermission,m.peak_wind as f32,m.repositions as f32][..])
    }
    pub(super) fn room_actor_tactics112_impl(&self)->PackedFloat32Array{
        if !self.room_scope112(){return PackedFloat32Array::new();}
        let mut out=Vec::new();
        for (i,e) in self.enemies.iter().enumerate(){
            if let Some(a)=self.room112.actors.iter().find(|a|a.z==e.z&&e.hp>0.){
                out.extend([i as f32,e.z as f32,a.role as f32,a.target.x,a.target.y,a.side,a.commits as f32,
                    (self.t-a.last).max(0.),a.los as u8 as f32]);
            }
        }
        PackedFloat32Array::from(out.as_slice())
    }
}
