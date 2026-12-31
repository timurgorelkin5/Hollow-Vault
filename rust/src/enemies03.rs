use super::*;

// All warnings and damaging areas are native simulation data, not visual
// timers. Render snapshots never affect combat. Kinds retain a stable
// 0..18 schema; shape 0=disk, 1=capsule, 2=ring, 3=sector.
#[derive(Clone,Copy)]
pub(super) struct Hazard03 {
    kind:i32, shape:i32, p:Vector2, q:Vector2, radius:f32, width:f32,
    warning:f32, warning_total:f32, active:f32, active_total:f32,
    damage:f32, owner:u32, fresh:bool, hit_cd:f32,
    velocity:Vector2, expand:f32, orbit:Vector2, orbit_r:f32, omega:f32,
    angle:f32, spawn_k:i32,
}
impl Hazard03 {
    fn new(kind:i32,shape:i32,p:Vector2,q:Vector2,radius:f32,width:f32,warn:f32,active:f32,damage:f32,owner:u32)->Self{
        Self{kind,shape,p,q,radius,width,warning:warn,warning_total:warn,active,active_total:active,damage,owner,
            fresh:true,hit_cd:0.,velocity:Vector2::ZERO,expand:0.,orbit:p,orbit_r:0.,omega:0.,angle:0.,spawn_k:-1}
    }
    fn contains(&self,p:Vector2)->bool{
        let d=p-self.p;
        match self.shape {
            0=>d.length()<=self.radius+5.5,
            1=>{let v=self.q-self.p;let l=v.dot(v);let f=if l<0.0001{0.}else{(d.dot(v)/l).clamp(0.,1.)};
                (p-(self.p+v*f)).length()<=self.radius+5.5},
            2=>(d.length()-self.radius).abs()<=self.width+5.5,
            _=>{let dist=d.length();dist<=self.radius+5.5&&(dist<5.||d.normalized_or_zero().dot((self.q-self.p).normalized_or_zero())>=self.width.cos())},
        }
    }
}
const TAU03:f32=std::f32::consts::TAU;
fn unit03(a:f32)->Vector2{Vector2::new(a.cos(),a.sin())}
fn perp03(v:Vector2)->Vector2{Vector2::new(-v.y,v.x)}

impl VaultCore {
    fn biome03(&self)->i32{self.order[self.floor as usize]}
    fn level03(&self)->f32{self.floor.clamp(0,3) as f32}
    fn time_factor03(&self)->f32{1./(1.+self.level03()*0.065)}
    fn make_enemy03(&mut self,p:Vector2,k:i32,boss:bool,minion:bool)->Enemy{
        self.next_enemy_id=self.next_enemy_id.wrapping_add(1).max(1);
        let floor=self.level03();let biome=self.biome03();
        let base=match (biome,k){(0,0)=>4.0,(0,1)=>3.2,(0,2)=>3.4,(1,0)=>4.1,(1,1)=>3.3,(1,2)=>5.1,(2,0)=>5.2,(2,1)=>3.8,(2,2)=>4.1,(3,0)=>3.8,(3,1)=>3.3,_=>4.5};
        let hp=if boss{91.+floor*31.}else if minion{(base+floor*0.8)*0.82}else{base+floor*1.35};
        Enemy{p,hp,max:hp,k,cool:0.72+self.rng.unit()*0.60,flash:0.,boss,phase:0,z:self.next_enemy_id,slow:0.,
            attack:-1,wind:0.,aim:Vector2::RIGHT,anchor:p,motion:0.,serial:0}
    }
    fn free_spawn03(&self,p:Vector2,r:f32,player_gap:f32)->bool{
        self.valid(p,r)&&p.distance_to(self.p)>=player_gap&&self.enemies.iter().all(|e|e.hp<=0.||e.p.distance_to(p)>if e.boss{r+27.}else{r+14.})
    }
    fn choose_spawn03(&mut self,r:f32,gap:f32)->Option<Vector2>{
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
        let boss=self.rooms[self.room].unwrap().kind==4;
        if boss{
            let anchors=[Vector2::new(320.,111.),Vector2::new(320.,258.),CENTER,Vector2::new(100.,185.),Vector2::new(540.,185.)];
            let mut selected=None;let mut best=-1.;
            for p in anchors {let d=p.distance_to(self.p);if self.valid(p,22.)&&d>best{selected=Some(p);best=d;}}
            let p=selected.or_else(||self.choose_spawn03(22.,105.)).unwrap_or(CENTER);
            let e=self.make_enemy03(p,0,true,false);self.enemies.push(e);
        }else{
            let n=4+self.floor.clamp(0,3) as usize*2+self.rng.range(3);
            // Every wave can contain all three of the current biome's actual
            // enemy archetypes, with independent attack timers.
            let rotate=self.rng.range(3);
            for i in 0..n{
                if let Some(p)=self.choose_spawn03(10.,92.){
                    let e=self.make_enemy03(p,((i+rotate)%3)as i32,false,false);self.enemies.push(e);
                }
            }
        }
        self.trap_clock03=self.trap_clock03.min(2.1);
    }
    pub(super) fn setup_traps03(&mut self){
        self.hazards03.clear();
        self.trap_serial03=0;self.trap_clock03=1.9+self.rng.unit()*0.65;
    }
    fn put_hazard03(&mut self,h:Hazard03){if self.hazards03.len()<135{self.hazards03.push(h);}}
    fn disk03(&mut self,kind:i32,p:Vector2,r:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,0,p,p,r,0.,warn,active,dmg,owner));
    }
    fn line03(&mut self,kind:i32,p:Vector2,q:Vector2,r:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,1,p,q,r,0.,warn,active,dmg,owner));
    }
    fn sector03(&mut self,kind:i32,p:Vector2,dir:Vector2,reach:f32,half:f32,warn:f32,active:f32,dmg:f32,owner:u32){
        self.put_hazard03(Hazard03::new(kind,3,p,p+dir*reach,reach,half,warn,active,dmg,owner));
    }
    fn ring03(&mut self,kind:i32,p:Vector2,r:f32,width:f32,expand:f32,warn:f32,active:f32,dmg:f32,owner:u32){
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
        let pending=self.hazards03.iter().filter(|h|h.spawn_k>=0&&h.warning>0.).count();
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
        let offset=if e.boss{18.}else{9.};
        self.bullet(e.p+d*offset,d,speed,damage,true,self.biome03()*4+variant.clamp(0,3));
    }
    fn fan03(&mut self,e:Enemy,dir:Vector2,n:i32,step:f32,speed:f32,damage:f32,variant:i32){
        for j in 0..n{self.emit03(e,dir.rotated((j as f32-(n-1)as f32*0.5)*step),speed,damage,variant);}
    }
    fn volley03(&mut self,e:Enemy,n:i32,speed:f32,damage:f32,variant:i32,angle:f32,gap:bool){
        for j in 0..n {
            if gap&&(j==0||j==1){continue;}
            let a=angle+j as f32*TAU03/n as f32;self.emit03(e,unit03(a),speed,damage,variant);
        }
    }
    fn enemy_ready03(&self,e:Enemy,d:f32)->bool{
        if e.boss{return true;}
        match (self.biome03(),e.k){
            (0,0)=>d<49.,(0,1)=>d<115.,(0,2)=>d<255.,
            (1,0)=>d<88.,(1,1)=>d<270.,(1,2)=>d<142.,
            (2,0)=>d<59.,(2,1)=>d<129.,(2,2)=>d<270.,
            (3,0)=>d<252.,(3,1)=>d<132.,_=>d<275.,
        }
    }
    fn desired_enemy03(&self,e:Enemy,d:f32,dir:Vector2)->(Vector2,f32){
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
    fn prepare_enemy03(&mut self,e:&mut Enemy){
        let biome=self.biome03();let floor=self.level03();let rate=self.time_factor03();let p=self.p;let to=p-e.p;
        let dir=if to.length()>0.25{to.normalized_or_zero()}else{unit03(self.t+e.z as f32)};
        e.aim=dir;e.anchor=p;
        let s=e.serial;e.serial=e.serial.wrapping_add(1);
        let owner=e.z;
        if !e.boss {
            let code=biome*3+e.k;
            e.attack=code;
            let warn=match code{0=>0.56,1=>0.62,2=>0.51,3=>0.73,4=>0.78,5=>0.84,6=>0.7,7=>0.67,8=>0.77,9=>0.52,10=>0.63,_=>0.83}*rate;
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
        // A recognizable loop per biome, with a genuinely different loop
        // below half health. Summons have their own floor telegraphs.
        let code=match (biome,phase){
            (0,0)=>[100,101,100,102][s as usize%4],
            (0,_)=>[104,105,100,102,105][s as usize%5],
            (1,0)=>[200,201,200,202][s as usize%4],
            (1,_)=>[203,204,205,202,204][s as usize%5],
            (2,0)=>[300,301,302,303][s as usize%4],
            (2,_)=>[304,305,306,303,301][s as usize%5],
            (3,0)=>[400,401,402,403][s as usize%4],
            _=>[404,405,406,403,400][s as usize%5],
        };
        e.attack=code;
        let warn=(match code{
            100=>0.85,101=>0.72,102=>0.95,104=>0.90,105=>0.83,
            200=>0.88,201=>0.91,202=>0.96,203=>0.89,204=>1.0,205=>0.77,
            300=>0.91,301=>0.87,302=>0.91,303=>0.97,304=>1.02,305=>0.71,306=>0.84,
            400=>0.73,401=>0.96,402=>0.91,403=>0.96,404=>1.0,405=>0.89,_=>0.82,
        })*if phase==0{rate}else{rate*0.94};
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
    fn finish_enemy_attack03(&mut self,e:&mut Enemy){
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
            base*rate*if p==0{1.16}else{1.0}
        }else{
            let base=match e.attack{0=>1.0,1=>1.25,2=>1.48,3=>1.36,4=>1.52,5=>1.84,6=>1.42,7=>1.22,8=>1.68,9=>1.16,10=>1.33,_=>1.71};
            (base+self.rng.unit()*0.36)*rate
        };
        e.wind=0.;e.attack=-1;
    }
    pub(super) fn enemy_update03(&mut self,d:f32){
        if self.enemies.is_empty(){return;}
        let player=self.p;let biome=self.biome03();let f=self.level03();
        let mut contact=0.0f32;
        // Keep a stable snapshot so separation has no iteration-order bias.
        let positions:Vec<(Vector2,u32,bool)>=self.enemies.iter().filter(|e|e.hp>0.).map(|e|(e.p,e.z,e.boss)).collect();
        let n=self.enemies.len();
        for i in 0..n{
            let mut e=self.enemies[i];if e.hp<=0.{continue;}
            let frozen=e.slow>0.;e.slow=(e.slow-d).max(0.);e.flash=(e.flash-d).max(0.);
            let speed_factor=if frozen{if e.boss{0.71}else{0.57}}else{1.};
            if e.boss&&e.phase==0&&e.hp<=e.max*0.5{
                e.phase=1;e.wind=0.;e.motion=0.;e.attack=-1;e.cool=0.74;e.serial=0;
                // Cancel old unexecuted attack telegraphs at an actual,
                // harmless phase-change pulse, not damage or lost boss HP.
                self.hazards03.retain(|h|h.owner!=e.z||h.warning<=0.);
                self.ring03(18,e.p,22.,6.,58.,0.28,0.65,0.,e.z);
            }
            let to=player-e.p;let dist=to.length();let dir=if dist>0.1{to/dist}else{e.aim};
            if e.wind>0.{
                e.wind-=d;
                if e.wind<=0.{self.finish_enemy_attack03(&mut e);}
            }else if e.motion>0.{
                e.motion=(e.motion-d).max(0.);
                let speed=if biome==3{280.}else if biome==2{267.}else{244.}+f*11.;
                let rem=(e.anchor-e.p).dot(e.aim);
                if rem>1.{e.p=self.move_at(e.p,e.aim*(speed*d*speed_factor).min(rem),8.);}
                if e.p.distance_to(player)<15.{contact=contact.max(1.);}
            }else{
                e.cool=(e.cool-d*speed_factor).max(0.);
                let (want,speed)=self.desired_enemy03(e,dist,dir);
                let mut sep=Vector2::ZERO;
                for (p0,z,boss) in positions.iter(){
                    if *z==e.z{continue;}
                    let v=e.p-*p0;let r=if e.boss||*boss{31.}else{18.};let dd=v.length();
                    if dd>0.01&&dd<r{sep+=v.normalized_or_zero()*(1.-dd/r)*0.88;}
                }
                let requested=want+sep;
                if requested.length()>0.01{
                    let step=requested.normalized_or_zero()*(speed*d*speed_factor*requested.length().min(1.));
                    e.p=self.steer03(e.p,step,if e.boss{19.}else{7.},e.z);
                }
                if e.cool<=0.&&self.enemy_ready03(e,e.p.distance_to(player)){self.prepare_enemy03(&mut e);}
            }
            if e.boss&&e.p.distance_to(player)<24.{contact=contact.max(1.);}
            self.enemies[i]=e;
        }
        if contact>0.{self.hurt(contact,1);}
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
            _=>{let a=unit03(self.rng.unit()*TAU03);let q=self.cap_end03(p,a,70.,3.);self.line03(3,p,q,8.0,0.90,1.25,1.,0);},
        }
    }
    pub(super) fn trap_update03(&mut self,d:f32){
        if self.unlocked||!self.enemies.iter().any(|e|e.hp>0.){
            self.hazards03.clear();return;
        }
        let alive:Vec<u32>=self.enemies.iter().filter(|e|e.hp>0.).map(|e|e.z).collect();
        let player=self.p;
        let invulnerable=self.inv>0.||self.dash_time>0.;
        let mut damage=0.0f32;let mut minions:Vec<(Vector2,i32)>=Vec::new();
        for h in &mut self.hazards03{
            if h.fresh{h.fresh=false;continue;}
            if h.warning>0.&&h.owner!=0&&!alive.contains(&h.owner){h.active=0.;h.warning=0.;continue;}
            let mut t=d;
            if h.warning>0.{
                if h.warning>d{h.warning-=d;continue;}
                t=(d-h.warning).max(0.);
                h.warning=0.;
                if h.spawn_k>=0{minions.push((h.p,h.spawn_k));h.spawn_k=-1;}
            }
            if h.active<=0.{continue;}
            h.active=(h.active-t).max(0.);
            h.hit_cd=(h.hit_cd-d).max(0.);
            if h.expand>0.{h.radius+=h.expand*t;}
            if h.orbit_r>0.{
                h.angle+=h.omega*t;h.p=h.orbit+unit03(h.angle)*h.orbit_r;h.q=h.p;
            }else if h.velocity.length()>0.0001{h.p+=h.velocity*t;h.q+=h.velocity*t;}
            if h.active>0.&&h.damage>0.&&!invulnerable&&h.hit_cd<=0.&&h.contains(player){
                h.hit_cd=0.82;damage=damage.max(h.damage);
            }
        }
        self.hazards03.retain(|h|h.warning>0.||h.active>0.);
        for (p,k) in minions{
            let count=self.enemies.iter().filter(|e|!e.boss&&e.hp>0.).count();
            if count>=5{break;}
            let q=if self.free_spawn03(p,8.,24.){Some(p)}else{self.choose_spawn03(8.,45.)};
            if let Some(q)=q{let e=self.make_enemy03(q,k,false,true);self.enemies.push(e);}
        }
        if damage>0.{self.hurt(damage,3);}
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
}
