// Included by enemies04.rs: twenty additional boss patterns, no replacement of
// the previous attacks, ordinary mobs or collision geometry. Native hazard
// packet retains its 12 floats; shape/radius/endpoints are the actual damage.
const NEW_FIRST102:i32=1100;
const NEW_KIND102:i32=45;
fn new_slot102(phase:i32,serial:u32)->Option<usize>{
    let cycle=if phase==0{5}else{6};
    let slot=(serial%cycle) as usize;
    if slot==2{None}else{Some(if slot>2{slot-1}else{slot})}
}
fn field102(p:Vector2,r:f32)->Vector2{
    Vector2::new(p.x.clamp(43.+r,597.-r),p.y.clamp(69.+r,313.-r))
}
fn orbit_center102(p:Vector2)->Vector2{
    Vector2::new(p.x.clamp(143.,497.),p.y.clamp(158.,224.))
}
fn finite_end102(p:Vector2,dir:Vector2,l:f32)->Vector2{
    p+dir*p.distance_to(arena_end04(p,dir)).min(l)
}
fn lunge_speed102(b:i32)->f32{
    match b{0=>186.,2=>207.,4=>171.,5=>211.,6=>186.,8=>150.,_=>178.}
}
#[derive(Clone,Copy)]
enum Event102{
    Hazard(Hazard03),
    Fire{p:Vector2,dir:Vector2,count:i32,step:f32,speed:f32,damage:f32,variant:i32,owner:u32},
    Hatch{p:Vector2,k:i32,owner:u32},
}
impl VaultCore{
    // Bounded real boss displacement; calculate a reachable endpoint with the
    // real core collision radius, not the art's transparent/tentacle bounds.
    fn plan_lunge102(&self,e:&mut Enemy,d:Vector2,len:f32){
        let dir=d.normalized_or_zero();let r=self.boss_move_radius09();
        let mut best=e.p;let mut best_score=-1.;
        for a in [0.,0.46,-0.46,0.84,-0.84,1.3,-1.3,3.14159265]{
            let v=dir.rotated(a);let target=self.boss_center09(e.p+v*len);
            let delta=target-e.p;let dd=delta.length();
            if dd<1.{continue;}
            let end=self.cap_end03(e.p,delta/dd,dd,r);
            let score=end.distance_to(e.p)*(1.-a.abs()*0.13).max(0.42);
            if score>best_score{best=end;best_score=score;}
            if a==0.&&end.distance_to(e.p)>len*0.68{break;}
        }
        e.anchor=best;let v=best-e.p;
        if v.length()>0.1{e.aim=v.normalized_or_zero();}
    }
    fn safe_point102(&self,wanted:Vector2,player:Vector2,min_gap:f32,r:f32,other:&[Vector2])->Option<Vector2>{
        // Deterministic alternatives if a desired mask, cocoon or portal is
        // inside a pillar or too close to the hero; no guaranteed hit spawn.
        for j in 0..28{
            let off=if j==0{Vector2::ZERO}else{unit03(j as f32*2.39996)*(12.+(j/4)as f32*14.)};
            let p=field102(wanted+off,r+3.);
            if self.valid(p,r.min(10.))&&p.distance_to(player)>=min_gap&&other.iter().all(|q|q.distance_to(p)>r*2.+18.){return Some(p);}
        }
        for y in 0..5{for x in 0..11{
            let p=field102(Vector2::new(72.+x as f32*49.,88.+y as f32*52.),r+3.);
            if self.valid(p,r.min(10.))&&p.distance_to(player)>=min_gap&&other.iter().all(|q|q.distance_to(p)>r*2.+18.){return Some(p);}
        }}
        None
    }
    fn moving_disk102(&mut self,kind:i32,p:Vector2,dir:Vector2,r:f32,speed:f32,warn:f32,active:f32,dmg:f32,owner:u32)->Hazard03{
        let mut h=Hazard03::new(kind,0,p,p,r,0.,warn,active,dmg,owner);
        h.velocity=dir.normalized_or_zero()*speed;h
    }
    fn sweep102(&mut self,kind:i32,shape:i32,center:Vector2,a:f32,reach:f32,width:f32,omega:f32,warn:f32,active:f32,damage:f32,owner:u32){
        let q=if shape==1{finite_end102(center,unit03(a),reach)}else{center+unit03(a)*reach};
        let radius=if shape==1{width}else{reach};
        let span=if shape==1{0.}else{width};
        let mut h=Hazard03::new(kind,shape,center,q,radius,span,warn,active,damage,owner);
        h.orbit=center;h.orbit_r=reach;h.angle=a;h.omega=omega;self.put_hazard03(h);
    }
    fn orbit102(&mut self,kind:i32,center:Vector2,a:f32,r:f32,body:f32,omega:f32,grow:f32,warn:f32,active:f32,dmg:f32,owner:u32,emitter:i32){
        let at=center+unit03(a)*r;let mut h=Hazard03::new(kind,0,at,at,body,0.,warn,active,dmg,owner);
        h.orbit=center;h.orbit_r=r;h.angle=a;h.omega=omega;h.orbit_grow102=grow;
        h.emit102=emitter;h.pulse102=if emitter==3{0.60}else{0.};self.put_hazard03(h);
    }
    fn emit_source102(&mut self,kind:i32,at:Vector2,dir:Vector2,r:f32,warn:f32,active:f32,owner:u32,emitter:i32){
        let mut h=Hazard03::new(kind,0,at,at,r,0.,warn,active,0.75,owner);
        h.emit102=emitter;h.emit_dir102=dir.normalized_or_zero();self.put_hazard03(h);
    }
    fn prepare_boss102(&mut self,e:&mut Enemy,kind:i32,dir:Vector2,p:Vector2){
        let b=self.biome03();let ph=e.phase;let owner=e.z;let o=e.p;
        e.attack=NEW_FIRST102+kind-NEW_KIND102;
        let rate=self.time_factor03();let side=if (e.serial/3)&1==0{1.}else{-1.};
        let base=match kind{45|47|51|55|59=>0.88,46|50|54|56|62=>0.98,48|49|52|53|57|60|61|63=>1.0,_=>1.08};
        let warn=(base*rate*if ph==0{1.}else{0.96}).max(0.69);
        e.wind=warn;
        // These are actual dynamic attack paths: all delay starts before
        // collision; direction and lunge destination lock during windup.
        match kind{
            45=>{ // Regent: finite rotating scythe (not a static sector).
                self.sweep102(kind,3,o,dir.angle()-side*0.82,115.,0.42,side*1.50,warn,1.10,1.15,owner);
            },
            46=>{ // Wraith chases while the Regent makes one bounded lunge.
                self.plan_lunge102(e,dir,55.);
                if let Some(at)=self.safe_point102(o+dir*56.,p,48.,12.,&[]){
                    let mut h=self.moving_disk102(kind,at,dir,12.,72.,warn+0.12,2.25,1.05,owner);
                    h.seek102=72.;h.turn102=2.1;self.put_hazard03(h);
                }
            },
            47=>{ // The growing spore splits at its *actual* endpoint.
                if let Some(at)=self.safe_point102(o+dir*45.,p,46.,14.,&[]){
                    let mut h=self.moving_disk102(kind,at,dir,14.,105.,warn,0.95,1.05,owner);
                    h.end102=1;self.put_hazard03(h);
                }
            },
            48=>{ // Two delayed fungal buds send expanding rings + offspring.
                let alive=self.enemies.iter().filter(|z|!z.boss&&z.hp>0.).count();
                let pending=self.hazards03.iter().filter(|h|h.spawn_k>=0&&(h.warning>0.||h.end102==4&&h.active>0.)).count();
                let mut pts=vec![];
                for j in 0..2{
                    let wanted=o+dir.rotated(if j==0{1.20}else{-1.20})*84.;
                    if let Some(at)=self.safe_point102(wanted,p,57.,13.,&pts){
                        pts.push(at);
                        let mut h=Hazard03::new(kind,2,at,at,12.,7.,warn+j as f32*0.42,0.80,0.96,owner);
                        h.expand=58.;if alive+pending+j<5{h.spawn_k=if j==0{0}else{2};}
                        self.put_hazard03(h);
                    }
                }
            },
            49=>{ // Magnetic field attracts locally; follow-up hammer lane.
                let at=field102(p+perp03(dir)*side*45.,37.);
                self.disk03(kind,at,37.,warn,1.75,0.90,owner);
                let a=field102(at-dir*56.,8.);let q=field102(at+dir*56.,8.);
                self.line03(kind,a,q,8.,warn+0.68,0.42,1.18,owner);
            },
            50=>{ // Forge ram: boss physically travels along the exact trail.
                self.plan_lunge102(e,dir,93.);
                let end=e.anchor;let n=o.distance_to(end);
                if n>3.{self.line03(kind,o,end,9.,warn,0.72,1.15,owner);}
                self.disk03(kind,end,22.,warn+n/lunge_speed102(b)+0.05,0.48,1.30,owner);
            },
            51=>{ // Two finite rays open further instead of closing their gap.
                for side2 in [-1.,1.]{
                    self.sweep102(kind,1,o,dir.angle()+side2*0.60,170.,5.5,side2*0.52,warn,1.15,1.12,owner);
                }
            },
            52=>{ // Three orbiting shards with two live rotating chord beams.
                let center=orbit_center102(o);let a=dir.angle()+side*0.40;let r=63.;let omega=side*0.84;
                for j in 0..3{
                    self.orbit102(kind,center,a+j as f32*TAU03/3.,r,8.,omega,0.,warn,1.80,0.90,owner,0);
                }
                for j in 0..2{
                    let ang=a+j as f32*TAU03/3.;let a0=center+unit03(ang)*r;let q=center+unit03(ang+TAU03/3.)*r;
                    let mut h=Hazard03::new(kind,1,a0,q,5.5,0.,warn,1.80,1.1,owner);
                    h.orbit=center;h.orbit_r=r;h.angle=ang;h.omega=omega;h.chord102=TAU03/3.;self.put_hazard03(h);
                }
            },
            53=>{ // Limited tidal crests advance in three separated lanes.
                let axis=if dir.x.abs()>dir.y.abs(){Vector2::new(dir.x.signum(),0.)}else{Vector2::new(0.,dir.y.signum())};
                let cross=perp03(axis);let mut pts:Vec<Vector2>=vec![];
                for j in -1i32..=1{
                    let mut at=field102(p-axis*86.+cross*j as f32*91.,20.);
                    if pts.iter().any(|q|q.distance_to(at)<55.){at=field102(at+cross*j as f32*48.,20.);}
                    if pts.iter().any(|q|q.distance_to(at)<55.){continue;}
                    pts.push(at);let half=if j==0{41.}else{29.};
                    let a=field102(at-cross*half,9.);let q=field102(at+cross*half,9.);
                    self.move_line03(kind,a,q,9.,axis*74.,warn+j.abs()as f32*0.22,1.35,1.08,owner);
                }
            },
            54=>{ // Broad lurch; tentacle strikes stagger along traversed path.
                self.plan_lunge102(e,perp03(dir)*side,76.);
                let end=e.anchor;
                for j in 0..3{
                    let from=o.lerp(end,j as f32/2.);
                    let a=dir.rotated((j as f32-1.)*0.34);
                    let q=finite_end102(from,a,70.+j as f32*17.0);
                    self.line03(kind,from,q,10.,warn+j as f32*0.19,0.62,1.12,owner);
                    self.disk03(kind,q,15.,warn+j as f32*0.19+0.22,0.42,1.04,owner);
                }
            },
            55=>{ // False masks fire from their own physical positions.
                let mut pts=vec![];
                for j in 0..3{
                    let wanted=p+unit03(dir.angle()+j as f32*TAU03/3.+0.65)*90.;
                    if let Some(at)=self.safe_point102(wanted,p,64.,12.,&pts){
                        pts.push(at);self.emit_source102(kind,at,at.direction_to(p),12.,warn+j as f32*0.24,0.48,owner,1);
                    }
                }
            },
            56=>{ // Two pursuing phantoms while the boss sidesteps in space.
                self.plan_lunge102(e,perp03(dir)*(-side),95.);
                let mut pts=vec![];
                for j in 0..2{
                    let wanted=o+dir.rotated(if j==0{0.72}else{-0.72})*62.;
                    if let Some(at)=self.safe_point102(wanted,p,50.,10.,&pts){
                        pts.push(at);let mut h=self.moving_disk102(kind,at,dir,10.,67.,warn+j as f32*0.34,1.90,1.05,owner);
                        h.seek102=67.;h.turn102=1.65;self.put_hazard03(h);
                    }
                }
            },
            57=>{ // Linked gateways: delayed projectiles actually originate at exits.
                let axis=perp03(dir);let mut pts=vec![];
                for j in [-1.,1.]{
                    if let Some(at)=self.safe_point102(p+axis*j*94.,p,70.,13.,&pts){pts.push(at);}
                }
                if pts.len()==2{
                    self.line03(kind,pts[0],pts[1],5.,warn+0.29,0.38,1.05,owner);
                }
                for (j,at) in pts.iter().enumerate(){
                    let aim=(*at).direction_to(p).rotated(if j==0{0.16}else{-0.16});
                    self.emit_source102(kind,*at,aim,13.,warn+j as f32*0.34,0.90,owner,2);
                }
            },
            58=>{ // True growing spiral, moving constellation rather than fixed orbit.
                self.plan_lunge102(e,perp03(dir)*side,67.);
                let center=orbit_center102(o);
                for j in 0..3{
                    let a=dir.angle()+j as f32*TAU03/3.;self.orbit102(kind,center,a,32.+j as f32*3.,9.,side*1.25,18.5,warn+j as f32*0.13,2.10,1.06,owner,0);
                }
            },
            59=>{ // Root tip grows each tick; only the grown extent can hit.
                for j in 0..2{
                    let a=dir.rotated(if j==0{-0.37}else{0.37});
                    let from=field102(o+perp03(dir)*(if j==0{-19.}else{19.}),8.);
                    let reach=from.distance_to(finite_end102(from,a,165.));
                    let q=from+a*reach.min(16.);
                    let mut h=Hazard03::new(kind,1,from,q,7.,0.,warn+j as f32*0.30,1.60,1.10,owner);
                    h.grow102=110.;h.reach102=reach;self.put_hazard03(h);
                }
            },
            60=>{ // Living pods hatch at the actual moving position on expiry.
                let alive=self.enemies.iter().filter(|z|!z.boss&&z.hp>0.).count();
                let pending=self.hazards03.iter().filter(|h|h.spawn_k>=0&&(h.warning>0.||h.end102==4&&h.active>0.)).count();
                let mut pts=vec![];
                for j in 0..2{
                    let a=dir.rotated(if j==0{0.90}else{-0.90});
                    if let Some(at)=self.safe_point102(o+a*64.,p,57.,12.,&pts){
                        pts.push(at);let mut h=self.moving_disk102(kind,at,a,12.,57.,warn+j as f32*0.28,1.80,0.95,owner);
                        h.seek102=57.;h.turn102=1.4;h.end102=4;
                        if alive+pending+j<5{h.spawn_k=if j==0{0}else{2};}
                        self.put_hazard03(h);
                    }
                }
            },
            61=>{ // Bouncing mass leaves temporary real slow-puddles.
                let a=dir.rotated(side*0.24);
                if let Some(at)=self.safe_point102(o+a*58.,p,45.,14.,&[]){
                    let mut h=self.moving_disk102(kind,at,a,14.,112.,warn,2.60,1.06,owner);
                    h.bounce102=true;h.trail102=true;h.pulse102=0.38;self.put_hazard03(h);
                }
            },
            62=>{ // Large slime bifurcates into two independently seeking lobes.
                self.plan_lunge102(e,dir,58.);
                if let Some(at)=self.safe_point102(o+dir*62.,p,50.,18.,&[]){
                    let mut h=self.moving_disk102(kind,at,dir,18.,83.,warn,1.0,1.15,owner);
                    h.end102=2;self.put_hazard03(h);
                }
            },
            63=>{ // The three moving eyes each emit real periodic projectiles.
                let center=orbit_center102(o);
                for j in 0..3{
                    let a=dir.angle()+j as f32*TAU03/3.;self.orbit102(kind,center,a,58.,11.,side*1.32,0.,warn+j as f32*0.20,2.0,1.0,owner,3);
                }
            },
            64=>{ // Moving gravity wells collapse to local outward shock rings.
                let mut pts=vec![];
                for j in 0..2{
                    let a=perp03(dir)*(if j==0{1.}else{-1.});
                    if let Some(at)=self.safe_point102(p+a*76.,p,60.,28.,&pts){
                        pts.push(at);let mut h=self.moving_disk102(kind,at,-a,28.,31.,warn+j as f32*0.38,1.40,1.08,owner);
                        h.end102=3;self.put_hazard03(h);
                    }
                }
            },
            _=>{},
        }
    }
    fn finish_boss102(&mut self,e:&mut Enemy)->bool{
        if !(NEW_FIRST102..NEW_FIRST102+20).contains(&e.attack){return false;}
        let kind=NEW_KIND102+e.attack-NEW_FIRST102;
        if matches!(kind,46|50|54|56|58|62){
            let dis=e.p.distance_to(e.anchor);
            e.motion=if dis>2.{dis/lunge_speed102(self.biome03())+0.018}else{0.};
        }
        // Keep the new dynamic sequence meaningful without a second major
        // cast occupying the same instant; prior attack recoveries unchanged.
        let min=match kind{47|48|52|56|58|60|61|62|63|64=>1.18,_=>0.91};
        let base=match kind{45|51|55|59=>1.42,50|54|57=>1.58,_=>1.75};
        e.cool=(base*self.time_factor03()*if e.phase==0{1.16}else{1./BOSS_PHASE2_PACE10}/BOSS_PACE09).max(min);
        e.wind=0.;e.attack=-1;true
    }
    pub(super) fn slime_walk102(&self)->f32{
        if self.hazards03.iter().any(|h|h.kind==61&&h.shape==0&&!h.bounce102&&h.warning<=0.&&h.active>0.&&h.contains(self.p)){0.70}else{1.0}
    }
    fn event102(&mut self,event:Event102,alive:&[u32],minions:&mut Vec<(Vector2,i32)>){
        match event{
            Event102::Hazard(h)=>if alive.contains(&h.owner){self.put_hazard03(h);},
            Event102::Hatch{p,k,owner}=>if k>=0&&alive.contains(&owner){minions.push((p,k));},
            Event102::Fire{p,dir,count,step,speed,damage,variant,owner}=>{
                if !alive.contains(&owner)||p.distance_to(self.p)<36.{return;}
                for j in 0..count{
                    let a=dir.rotated((j as f32-(count-1)as f32*0.5)*step);
                    let at=self.cap_end03(p,a,8.,2.);
                    if self.valid(at,2.)&&at.distance_to(self.p)>24.{
                        self.bullet(at,a,speed*BOSS_PROJECTILE_PACE101,damage*BOSS_DMG09,true,self.biome03()*4+variant);
                    }
                }
            }
        }
    }
}
// New movement is a separate branch; old kinds 0..44 remain byte-for-byte
// identical to the previous simulation. Child hazards receive raw damage, then
// the authoritative owner multiplier once at insertion, never twice.
fn tick_hazard102(h:&mut Hazard03,t:f32,player:Vector2,ended:bool,events:&mut Vec<Event102>){
    if h.expand!=0.{h.radius=(h.radius+h.expand*t).max(0.);}
    if h.seek102>0.{
        let want=(player-h.p).angle();let old=if h.velocity.length()>0.1{h.velocity.angle()}else{want};
        let a=old+((want-old+std::f32::consts::PI).rem_euclid(TAU03)-std::f32::consts::PI).clamp(-h.turn102*t,h.turn102*t);
        h.velocity=unit03(a)*h.seek102;
    }
    if h.orbit_r>0.{
        h.angle+=h.omega*t;
        if h.shape==1{
            if h.chord102!=0.{
                h.p=h.orbit+unit03(h.angle)*h.orbit_r;h.q=h.orbit+unit03(h.angle+h.chord102)*h.orbit_r;
            }else{h.p=h.orbit;h.q=finite_end102(h.orbit,unit03(h.angle),h.orbit_r);}
        }else if h.shape==3{
            h.p=h.orbit;h.q=h.orbit+unit03(h.angle)*h.radius;
        }else{
            h.orbit_r=(h.orbit_r+h.orbit_grow102*t).clamp(20.,75.);
            h.p=h.orbit+unit03(h.angle)*h.orbit_r;h.q=h.p;
        }
    }else if h.grow102>0.&&h.shape==1{
        let d=h.q-h.p;let len=(d.length()+h.grow102*t).min(h.reach102);
        h.q=h.p+d.normalized_or_zero()*len;
    }else if h.velocity.length()>0.0001{
        let next=h.p+h.velocity*t;
        if h.shape==0{
            let p=field102(next,h.radius);
            if h.bounce102{
                if (p.x-next.x).abs()>0.001{h.velocity.x=-h.velocity.x;}
                if (p.y-next.y).abs()>0.001{h.velocity.y=-h.velocity.y;}
            }
            h.p=p;h.q=p;
        }else{h.p=field102(next,h.radius);h.q=field102(h.q+h.velocity*t,h.radius);}
    }
    if h.active>0.&&(h.emit102!=0||h.trail102){
        h.timer102-=t;
        if h.timer102<=0.{
            if h.trail102{
                let p=h.p;
                let mut pool=Hazard03::new(h.kind,0,p,p,10.,0.,0.16,1.10,0.74,h.owner);
                pool.expand=2.7;events.push(Event102::Hazard(pool));
            }
            if h.emit102!=0{
                let (n,step,speed,dmg,variant)=match h.emit102{1=>(3,0.21,132.,1.02,1),2=>(4,0.25,136.,1.04,2),_=>(2,0.20,143.,1.05,3)};
                let dir=if h.emit102==3{(player-h.p).normalized_or_zero()}else{h.emit_dir102};
                if dir.length()>0.1{events.push(Event102::Fire{p:h.p,dir,count:n,step,speed,damage:dmg,variant,owner:h.owner});}
                if h.pulse102<=0.{h.emit102=0;}
            }
            h.timer102=h.pulse102.max(0.05);
        }
    }
    if ended&&h.end102!=0{
        let a=if h.velocity.length()>0.1{h.velocity.angle()}else{(player-h.p).angle()};
        match h.end102{
            1=>for j in -1i32..=1{
                let d=unit03(a+j as f32*0.66);let p=field102(h.p+d*8.,9.);
                let mut c=Hazard03::new(h.kind,0,p,p,8.,0.,0.16+j.abs()as f32*0.06,1.20,0.91,h.owner);
                c.velocity=d*68.;c.expand=1.65;events.push(Event102::Hazard(c));
            },
            2=>for j in [-1.,1.]{
                let d=unit03(a+j*0.78);let p=field102(h.p+d*15.,10.);
                let mut c=Hazard03::new(h.kind,0,p,p,10.,0.,0.24,1.70,1.02,h.owner);
                c.velocity=d*62.;c.seek102=62.;c.turn102=1.35;events.push(Event102::Hazard(c));
            },
            3=>{
                let mut c=Hazard03::new(h.kind,2,h.p,h.p,12.,7.,0.16,0.85,1.16,h.owner);
                c.expand=104.;events.push(Event102::Hazard(c));
            },
            4=>if h.spawn_k>=0{events.push(Event102::Hatch{p:h.p,k:h.spawn_k,owner:h.owner});h.spawn_k=-1;},
            _=>{},
        }
        h.end102=0;
    }
}
