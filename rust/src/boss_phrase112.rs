// Original 0.11.2 multi-beat boss combat. The previously authored hazards
// 0..64 and all original attacks are still present. These attack phrases
// really emit staggered, mobile hostile projectiles under one commitment,
// with one reserved navigable lane, actual collision and physical recovery.
const FIRST_PHRASE112:i32=1120;
const LAST_PHRASE112:i32=1139;
const HOSTILE_PHRASE_CAP112:usize=66;
#[derive(Clone,Copy)]
pub(super) struct BossPhrase112{
    owner:u32,id:i32,phase:i32,stage:i32,left:f32,total:f32,beat:u8,beats:u8,
    beat_wait:f32,interval:f32,active_total:f32,recovery:f32,age:f32,
    aim:Vector2,escape:Vector2,source:Vector2,boss:Vector2,move_to:Vector2,
    serial:u32,emitted:u32,skipped:u32,side:f32,
}
impl Default for BossPhrase112{
    fn default()->Self{Self{owner:0,id:-1,phase:0,stage:0,left:0.,total:0.,beat:0,beats:0,
        beat_wait:0.,interval:0.,active_total:0.,recovery:0.,age:0.,aim:Vector2::RIGHT,
        escape:CENTER,source:CENTER,boss:CENTER,move_to:CENTER,serial:0,emitted:0,skipped:0,side:1.}}
}
// Native 0.11.3 redrawn silhouettes for biome5/7 only; all eight other
// bosses retain their original bounds and dimensions. No runtime scaling.
const HALF112:[(f32,f32);10]=[(64.,51.),(66.,48.),(60.,61.),(56.,53.),
    (107.,77.),(55.,55.),(115.,90.),(55.,55.),(114.,96.),(125.,91.)];
const BODY112:[[(f32,f32);2];10]=[
    [(104.,85.),(104.,77.)],[(104.,80.),(104.,77.)],[(104.,79.),(104.,69.)],[(104.,95.),(104.,96.)],
    [(211.,151.),(211.,124.)],[(104.,104.),(104.,71.)],[(177.,176.),(220.,161.)],
    [(87.,104.),(104.,103.)],[(208.,176.),(216.,149.)],[(232.,169.),(232.,135.)],
];
#[derive(Clone,Copy)]
struct PhraseSpec112{beats:u8,interval:f32,wind:f32,recovery:f32}
fn spec112(b:i32,phase:i32)->PhraseSpec112{
    let (beats,interval,wind,recovery)=match (b,phase){
        (0,0)=>(3,0.51,0.87,0.62),(0,_)=>(4,0.46,0.86,0.56), // bone crescents
        (1,0)=>(3,0.62,0.98,0.71),(1,_)=>(4,0.52,0.98,0.63), // successive spores
        (2,0)=>(3,0.66,0.95,0.67),(2,_)=>(4,0.55,0.96,0.62), // forging lanes
        (3,0)=>(3,0.49,0.87,0.62),(3,_)=>(4,0.44,0.87,0.58), // optical rifraction
        (4,0)=>(3,0.68,1.00,0.75),(4,_)=>(4,0.59,1.00,0.69), // tidal steps
        (5,0)=>(3,0.55,0.91,0.65),(5,_)=>(4,0.48,0.91,0.61), // mask interleave
        (6,0)=>(3,0.50,0.91,0.66),(6,_)=>(4,0.46,0.91,0.61), // geometric curves
        (7,0)=>(3,0.66,0.99,0.74),(7,_)=>(4,0.57,0.98,0.68), // thorns
        (8,0)=>(3,0.61,0.99,0.75),(8,_)=>(4,0.55,1.00,0.68), // splitting droplets
        (9,0)=>(3,0.55,1.00,0.79),_=>(4,0.50,1.04,0.74),// cosmic waves
    };
    PhraseSpec112{beats,interval,wind,recovery}
}
impl VaultCore{
    pub(super) fn boss_size_data112_impl(&self)->PackedFloat32Array{
        let b=self.biome03().clamp(0,9)as usize;let phase=self.enemies.iter().find(|e|e.boss&&e.hp>0.).map(|e|e.phase.clamp(0,1)as usize).unwrap_or(0);
        let (w,h)=BODY112[b][phase];let scale=1.0;let (hw,hh)=HALF112[b];
        PackedFloat32Array::from(&[scale,w*scale,h*scale,hw,hh,self.boss_radius04(),self.boss_contact09(),self.boss_move_radius09()][..])
    }
    fn reset_phrase112(&mut self){self.boss_phrase112=BossPhrase112::default();}
    fn cancel_phrase112(&mut self,owner:u32,clear_shots:bool){
        if self.boss_phrase112.owner==owner{let serial=self.boss_phrase112.serial;self.reset_phrase112();self.boss_phrase112.serial=serial;}
        if clear_shots{self.bullets.retain(|b|!b.hostile||b.motion112.owner!=owner);}
    }
    fn escape112(&self,e:Enemy,aim:Vector2)->Vector2{
        // Sample actual collision-valid exit endpoints and intermediate paths.
        // Prefer a broad open route instead of selecting a random wall/corner.
        let p=self.p;let obs=Self::obstacles(self.shape());let mut best=None;let mut score=-1e30;
        for i in 0..20 {
            let d=unit03(i as f32*TAU03/20.);
            let q=p+d*72.;let q2=p+d*44.;
            if !self.valid(q,9.)||!self.valid(q2,8.)||!Self::clear_segment03(p,q,&obs){continue;}
            if q.distance_to(e.p)<self.boss_contact09()+20.{continue;}
            let mut s=q.distance_to(e.p)*0.20+(1.-d.dot(aim))*11.;
            s+=q.x.min(640.-q.x)*0.08+q.y.min(376.-q.y)*0.09;
            for h in &self.hazards03{if h.damage>0.&&h.warning<=0.&&h.active>0.2&&(h.contains(q)||h.contains(q2)){s-=100.;}}
            for b in &self.bullets{if b.hostile&&b.life>0.&&b.p.distance_to(q)<38.{s-=18.;}}
            if s>score{score=s;best=Some(q);}
        }
        best.unwrap_or_else(||self.safe_point102(p-aim*66.,p,42.,8.,&[]).unwrap_or(p))
    }
    fn move_target112(&self,e:Enemy,aim:Vector2,side:f32,beat:u8)->Vector2{
        let b=self.biome03();let span=match b{0|2=>74.,3|5|6=>88.,4=>60.,9=>48.,_=>42.};
        let tangent=perp03(aim)*side;let toward=if matches!(b,0|2|7|8){0.30}else{-0.10};
        let mut goal=e.p;let mut best=0.;let sign=if beat%2==0{1.}else{-1.};
        for a in [0.,0.46,-0.46,0.90,-0.90,1.30,-1.30]{
            let v=(tangent*sign+aim*toward).normalized_or_zero().rotated(a);
            let target=self.boss_center09(e.p+v*span);
            let dl=target-e.p;let len=dl.length();if len<5.{continue;}
            let q=self.cap_end03(e.p,dl/len,len,self.boss_move_radius09());
            if q.distance_to(self.p)<self.boss_contact09()+29.{continue;}
            let score=q.distance_to(e.p)*(1.-a.abs()*0.16);
            if score>best{goal=q;best=score;}
        }
        goal
    }
    fn prepare_phrase112(&mut self,e:&mut Enemy,code:i32,aim:Vector2){
        if !(FIRST_PHRASE112..=LAST_PHRASE112).contains(&code){return;}
        let s=spec112(self.biome03(),e.phase);
        let wind=(s.wind*self.time_factor03()).max(if e.phase==0{0.78}else{0.71});
        let interval=(s.interval*self.time_factor03().sqrt()).max(0.39);
        let active=0.16+(s.beats-1)as f32*interval+0.38;
        let side=if (e.serial+e.z)&1==0{1.}else{-1.};let serial=self.boss_phrase112.serial.wrapping_add(1).max(1);
        let escape=self.escape112(*e,aim);let goal=self.move_target112(*e,aim,side,0);
        self.boss_phrase112=BossPhrase112{owner:e.z,id:code,phase:e.phase,stage:1,left:wind,total:wind,
            beat:0,beats:s.beats,beat_wait:0.14,interval,active_total:active,recovery:s.recovery,age:0.,
            aim,escape,source:e.p,boss:e.p,move_to:goal,serial,emitted:0,skipped:0,side};
        e.attack=code;e.wind=wind;e.aim=aim;e.anchor=self.p;
    }
    fn finish_phrase112(&mut self,e:&mut Enemy)->bool{
        if !(FIRST_PHRASE112..=LAST_PHRASE112).contains(&e.attack){return false;}
        let st=&mut self.boss_phrase112;
        if st.owner!=e.z||st.phase!=e.phase{e.attack=-1;e.wind=0.;e.cool=0.72;return true;}
        st.stage=2;st.age=0.;st.left=st.active_total;st.total=st.active_total;
        // A whole attack phrase consumes one committed cast. Its final
        // recovery cannot accidentally overlap another unrelated windup.
        e.cool=st.active_total+st.recovery+0.06;e.wind=0.;e.attack=-1;
        true
    }
    fn phrase_steer112(&self,e:Enemy,base:(Vector2,f32))->(Vector2,f32){
        let st=self.boss_phrase112;
        if st.owner!=e.z||st.phase!=e.phase||st.stage!=2{return base;}
        let delta=st.move_to-e.p;
        if delta.length()<4.{return (base.0*0.50,base.1*0.70);}
        let b=self.biome03();let fast=if matches!(b,0|2|3|5|6){1.30}else if b==9{1.10}else{1.02};
        // Real centre movement through existing wall-aware sweep; not teleport.
        (delta.normalized_or_zero()*0.82+base.0*0.18,base.1*fast)
    }
    fn emit112(&mut self,e:Enemy,source:Vector2,dir:Vector2,speed:f32,damage:f32,style:i32,turn:f32,accel:f32,split:f32,curve:f32)->bool{
        let st=self.boss_phrase112;
        if self.dead||self.win||st.stage!=2||st.owner!=e.z{return false;}
        let count=self.bullets.iter().filter(|b|b.hostile&&b.life>0.).count();
        if count>=HOSTILE_PHRASE_CAP112||self.bullets.len()>=1000{return false;}
        let direction=dir.normalized_or_zero();if direction.length()<0.1{return false;}
        let at=if source.distance_to(e.p)<3.{self.cap_end03(source,direction,(self.boss_radius04()*0.66).clamp(18.,45.),2.)}
            else{self.cap_end03(source,direction,5.,2.)};
        // Every newly created projectile starts outside the immediate hit
        // radius. A hero closing the gap can deny an unsafe emission instead
        // of taking an untelegraphed unavoidable contact shot.
        if !self.valid(at,2.)||at.distance_to(self.p)<42.{return false;}
        let prior=self.bullets.len();self.bullet(at,direction,speed*BOSS_PROJECTILE_PACE101,damage*BOSS_DMG09,true,self.biome03()*4+style.clamp(0,3));
        if self.bullets.len()==prior{return false;}
        let b=&mut self.bullets[prior];b.life=3.45;
        b.motion112=ShotMotion112{owner:e.z,id:st.id,kind:if split>0.{4}else if turn.abs()>0.01&&accel.abs()>0.01{5}else if turn.abs()>0.01{2}else if accel.abs()>0.01{3}else{1},turn,accel,split,curve};
        self.boss_phrase112.emitted=self.boss_phrase112.emitted.saturating_add(1);self.boss_phrase112.source=source;true
    }
    fn ring_phrase112(&mut self,e:Enemy,source:Vector2,n:usize,offset:f32,speed:f32,damage:f32,style:i32,turn:f32,accel:f32,split:f32){
        let s=self.boss_phrase112;let gap=source.direction_to(s.escape);let center=if gap.length()>0.1{gap.angle()}else{s.aim.angle()+std::f32::consts::PI};
        // Preserve the same world-facing open sector across the beat. Curves
        // bend away from its borders; curved lanes never converge on exit.
        let half=if s.phase==0{0.64}else{0.54};
        for j in 0..n{
            let a=offset+j as f32*TAU03/n as f32;let rel=(a-center+std::f32::consts::PI).rem_euclid(TAU03)-std::f32::consts::PI;
            if rel.abs()<half+turn.abs()*0.50{continue;}
            let actual_turn=if turn==0.{0.}else{turn.abs()*rel.signum()};
            if !self.emit112(e,source,unit03(a),speed,damage,style,actual_turn,accel,split,0.95){self.boss_phrase112.skipped=self.boss_phrase112.skipped.saturating_add(1);}
        }
    }
    fn fork_phrase112(&mut self,e:Enemy,source:Vector2,dir:Vector2,n:usize,spread:f32,speed:f32,dmg:f32,style:i32,turn:f32,accel:f32,split:f32){
        let s=self.boss_phrase112;let escape=source.direction_to(s.escape);let aim=dir.normalized_or_zero();
        // Intentional gap through the fan's middle or reserved escape side.
        for j in 0..n{
            let j0=j as f32-(n-1)as f32*0.5;let a=aim.rotated(j0*spread);
            let gap:f32=if s.phase==0{0.40}else{0.33};
            if j0.abs()<0.1||escape.length()>0.1&&a.dot(escape)>gap.cos(){continue;}
            let curve=turn*j0.signum();
            if !self.emit112(e,source,a,speed,dmg,style,curve,accel,split,0.86){self.boss_phrase112.skipped=self.boss_phrase112.skipped.saturating_add(1);}
        }
    }
    fn lane_phrase112(&mut self,e:Enemy,axis:Vector2,speed:f32,dmg:f32,style:i32,offset:f32,accel:f32){
        let st=self.boss_phrase112;let horizontal=axis.x.abs()>axis.y.abs();
        let n=if horizontal{10}else{19};let half=if st.phase==0{52.}else{43.};
        for j in 0..n{
            let d=if horizontal{82.+j as f32*24.+offset}else{64.+j as f32*28.+offset};
            let target=if horizontal{st.escape.y}else{st.escape.x};
            if (d-target).abs()<half{continue;}
            let at=if horizontal{Vector2::new(if axis.x>0.{54.}else{586.},d.clamp(80.,304.))}
                else{Vector2::new(d.clamp(61.,579.),if axis.y>0.{81.}else{301.})};
            if !self.emit112(e,at,axis,speed,dmg,style,0.,accel,0.,0.68){self.boss_phrase112.skipped=self.boss_phrase112.skipped.saturating_add(1);}
        }
    }
    fn source_phrase112(&self,wanted:Vector2,others:&[Vector2])->Option<Vector2>{self.safe_point102(wanted,self.p,62.,8.,others)}
    fn cast_beat112(&mut self,e:Enemy){
        let st=self.boss_phrase112;let b=self.biome03();let phase=st.phase;let beat=st.beat;let k=beat as f32;let side=st.side;let o=e.p;let aim=st.aim;
        let live=(self.p-o).normalized_or_zero();
        // The entire phrase has a visible rhythm; follow-up targeting is
        // moderated instead of snapping an instant attack to the new player.
        let delta=aim.angle_to(live).clamp(-0.31,0.31);let a=aim.rotated(delta*k/3.);
        let late=phase as f32;let pace=self.level03();let speed=95.+pace*5.+late*12.;let dmg=0.90+late*0.10;
        match (b,phase){
            (0,0)=>{ // Regent: two crescent banks then a rotating open wreath.
                if beat<2{self.fork_phrase112(e,o,a.rotated(if beat==0{-0.30}else{0.30}),9,0.20,speed+26.,dmg,0,0.38,0.,0.);}
                else{self.ring_phrase112(e,o,16,aim.angle()+side*0.16,speed-6.,dmg,3,0.52,0.,0.);}
            },
            (0,_)=>{ // Alternating scythe angles and accelerating bone crest.
                if beat%2==0{self.ring_phrase112(e,o,18,aim.angle()+side*k*0.20,speed-12.,dmg,3,0.46,40.,0.);}
                else{self.fork_phrase112(e,o,a.rotated(side*if beat==1{0.39}else{-0.39}),11,0.17,speed+35.,dmg,1,0.18,0.,0.);}
            },
            (1,0)=>{ // Fungal spores grow from alternate living buds.
                let wanted=o+perp03(aim)*side*(if beat&1==0{73.}else{-73.});
                let at=self.source_phrase112(wanted,&[]).unwrap_or(o);
                self.ring_phrase112(e,at,13,aim.angle()+k*0.18,speed+16.,dmg,1,0.10,-35.,0.);
            },
            (1,_)=>{ // Staggered seed banks with delayed dispersal.
                let at=self.source_phrase112(o+aim.rotated(side*(k-1.5)*0.72)*76.,&[]).unwrap_or(o);
                if beat&1==0{self.ring_phrase112(e,at,12,aim.angle()+k*0.22,speed,dmg,1,0.28,-26.,0.);}
                else{self.fork_phrase112(e,at,at.direction_to(self.p),7,0.27,speed-6.,dmg,2,0.,18.,0.76);}
            },
            (2,0)=>{ // Forge staggered conveyors, common navigable lane.
                let axis=if beat==1{Vector2::new(-side,0.)}else{Vector2::new(side,0.)};
                self.lane_phrase112(e,axis,speed+12.,dmg,2,if beat==1{9.}else{0.},36.);
            },
            (2,_)=>{ // Orthogonal slugs interleave but never close the corridor.
                let axis=if beat%2==0{Vector2::new(if beat==0{side}else{-side},0.)}else{Vector2::new(0.,if beat==1{side}else{-side})};
                self.lane_phrase112(e,axis,speed+22.,dmg,2,if beat%2==1{12.}else{0.},18.);
            },
            (3,0)=>{ // Optical rotating apertures: opposite bends, fixed gap.
                self.ring_phrase112(e,o,18,aim.angle()+side*k*0.19,speed+14.,dmg,3,0.67,0.,0.);
            },
            (3,_)=>{ // Refraction alternates narrow lances and curved rings.
                if beat%2==0{self.fork_phrase112(e,o,a,11,0.18,speed+51.,dmg,3,0.22,0.,0.);}
                else{self.ring_phrase112(e,o,20,aim.angle()+k*side*0.23,speed-4.,dmg,2,0.72,24.,0.);}
            },
            (4,0)=>{ // Long tidal crests advance from alternating sides.
                let axis=if aim.x.abs()>aim.y.abs(){Vector2::new(aim.x.signum(),0.)}else{Vector2::new(0.,aim.y.signum())};
                self.lane_phrase112(e,if beat==1{-axis}else{axis},speed-6.,dmg,2,if beat==1{10.}else{0.},20.);
            },
            (4,_)=>{ // Crest, lurch, crest, retreating spray. Actual body moves.
                if beat%2==0{self.lane_phrase112(e,Vector2::new(if beat==0{side}else{-side},0.),speed-5.,dmg,2,k*4.,28.);}
                else{self.fork_phrase112(e,o,a.rotated(side*(k-2.)*0.22),11,0.23,speed+14.,dmg,1,0.34,-15.,0.);}
            },
            (5,0)=>{ // Three staggered masks fire from different valid positions.
                let want=self.p+unit03(aim.angle()+k*TAU03/3.+0.7)*96.;
                let at=self.source_phrase112(want,&[]).unwrap_or(o);
                self.fork_phrase112(e,at,at.direction_to(self.p),9,0.20,speed+28.,dmg,3,0.34,0.,0.);
            },
            (5,_)=>{ // Masks from two sides, then a boss-origin counter-wave.
                if beat==3{self.ring_phrase112(e,o,18,aim.angle()+k*0.17,speed+4.,dmg,3,0.50,-12.,0.);}
                else{let at=self.source_phrase112(self.p+unit03(aim.angle()+k*2.19+0.8)*108.,&[]).unwrap_or(o);self.fork_phrase112(e,at,at.direction_to(self.p),9,0.18,speed+34.,dmg,1,0.20,18.,0.);}
            },
            (6,0)=>{ // Geometric arcs turn physically, not static ring sprites.
                self.ring_phrase112(e,o,17,aim.angle()+side*k*0.27,speed+8.,dmg,0,0.96,10.,0.);
            },
            (6,_)=>{ // Linked constellation emitters, independent curved shots.
                let at=self.source_phrase112(o+perp03(aim)*side*(if beat&1==0{85.}else{-85.}),&[]).unwrap_or(o);
                self.ring_phrase112(e,at,15,aim.angle()+side*k*0.29,speed+7.,dmg,3,0.84,18.,0.);
            },
            (7,0)=>{ // Thorns erupt successively from opposite sides, safe fan.
                let at=self.source_phrase112(o+perp03(aim)*side*(if beat%2==0{61.}else{-61.}),&[]).unwrap_or(o);
                self.fork_phrase112(e,at,at.direction_to(self.p),11,0.19,speed+18.,dmg,1,0.10,25.,0.);
            },
            (7,_)=>{ // Root growth plus one advancing thorn row.
                if beat==1||beat==3{self.lane_phrase112(e,Vector2::new(if beat==1{side}else{-side},0.),speed-6.,dmg,1,k*3.,36.);}
                else{let at=self.source_phrase112(o+perp03(aim)*side*(if beat==0{74.}else{-74.}),&[]).unwrap_or(o);self.fork_phrase112(e,at,at.direction_to(self.p),11,0.20,speed+22.,dmg,2,0.42,0.,0.);}
            },
            (8,0)=>{ // Corrosive droplets split once at their actual endpoint.
                self.fork_phrase112(e,o,a.rotated(side*(k-1.)*0.21),7,0.29,speed+6.,dmg,1,0.11,-10.,0.88);
            },
            (8,_)=>{ // Mixed slowly widening droplets and sweeping sludge lanes.
                if beat%2==0{self.fork_phrase112(e,o,a.rotated(side*(k-1.)*0.18),9,0.23,speed+8.,dmg,2,0.14,-18.,0.78);}
                else{self.ring_phrase112(e,o,17,aim.angle()+k*0.19,speed-2.,dmg,3,0.26,20.,0.);}
            },
            (9,0)=>{ // Great eye's interlaced spiral with open escape aperture.
                self.ring_phrase112(e,o,21,aim.angle()+side*k*0.23,speed+15.,dmg,3,0.79,18.,0.);
            },
            _=>{ // Final phase, orbital banks interleave toward a shared safe route.
                let at=if beat%2==0{o}else{self.source_phrase112(o+perp03(aim)*side*(if beat==1{95.}else{-95.}),&[]).unwrap_or(o)};
                if beat%2==0{self.ring_phrase112(e,at,20,aim.angle()+side*k*0.35,speed+11.,dmg,3,0.90,24.,0.);}
                else{self.fork_phrase112(e,at,at.direction_to(self.p),13,0.17,speed+26.,dmg,0,0.50,-14.,0.);}
            },
        }
        // Alternate the actual movement target at each rhythmic beat. The
        // boss remains inside the authoritative scaled-body arena envelope.
        self.boss_phrase112.move_to=self.move_target112(e,aim,side,beat.wrapping_add(1));
    }
    pub(super) fn prune_phrase112(&mut self){
        let owner=self.boss_phrase112.owner;
        if owner==0&&self.rooms[self.room].map(|r|r.kind)!=Some(4){return;}
        if owner!=0&&(self.dead||self.win||!self.enemies.iter().any(|e|e.boss&&e.hp>0.&&e.z==owner)){
            self.cancel_phrase112(owner,true);
        }
        // Defensive cleanup for shots from an already completed previous
        // phrase, when a boss dies in the very same projectile update.
        if self.dead||self.win||!self.enemies.iter().any(|e|e.boss&&e.hp>0.){
            self.bullets.retain(|b|!b.hostile||b.motion112.owner==0);
        }
    }
    pub(super) fn tick_phrase112(&mut self,d:f32){
        let st=self.boss_phrase112;
        if st.stage==0{return;}
        let Some(e)=self.enemies.iter().find(|e|e.boss&&e.hp>0.&&e.z==st.owner).copied() else{self.cancel_phrase112(st.owner,true);return;};
        if self.dead||self.win||self.unlocked||e.phase!=st.phase||self.rooms[self.room].map(|r|r.kind)!=Some(4){self.cancel_phrase112(st.owner,true);return;}
        self.boss_phrase112.boss=e.p;
        if st.stage==1{self.boss_phrase112.left=e.wind.max(0.);return;}
        if st.stage==2{
            let p=&mut self.boss_phrase112;p.age+=d;p.left=(p.active_total-p.age).max(0.);p.beat_wait-=d;
            if self.boss_phrase112.beat<self.boss_phrase112.beats&&self.boss_phrase112.beat_wait<=0.{
                self.cast_beat112(e);
                let p=&mut self.boss_phrase112;p.beat+=1;p.beat_wait+=p.interval;
            }
            if self.boss_phrase112.left<=0.&&self.boss_phrase112.beat>=self.boss_phrase112.beats{
                let p=&mut self.boss_phrase112;p.stage=3;p.total=p.recovery;p.left=p.recovery;p.age=0.;
            }
        }else if st.stage==3{
            self.boss_phrase112.left=(st.left-d).max(0.);
            if self.boss_phrase112.left<=0.||e.wind>0.{self.boss_phrase112.stage=0;}
        }
    }
    pub(super) fn step_phrase_shot112(&mut self,b:&mut Bullet,d:f32){
        if !b.hostile||b.motion112.owner==0||b.life<=0.{return;}
        let m=b.motion112;
        if !self.enemies.iter().any(|e|e.boss&&e.hp>0.&&e.z==m.owner){b.life=0.;return;}
        if m.curve>0.{
            let t=d.min(m.curve);b.motion112.curve=(m.curve-d).max(0.);
            let cur=b.v.length();if cur>0.01{
                // Actual stasis/slow reductions remain dominant; accelerating
                // attack shots never negate a hero ability's slowed velocity.
                let a=if b.variant==71||cur<55.{0.}else{m.accel};
                let speed=(cur+a*t).clamp(cur.min(42.),320.);
                b.v=b.v.normalized_or_zero().rotated(m.turn*t)*speed;
            }
        }
        if m.split<=0.{return;}
        b.motion112.split=(m.split-d).max(0.);
        if b.motion112.split>0.{return;}
        // Parent splits only once and at its real surviving location. If the
        // hero is too near, the split is denied; no new projectile on top of it.
        if b.p.distance_to(self.p)<44.||!self.valid(b.p,2.){b.motion112.kind=1;return;}
        let count=self.bullets.iter().filter(|p|p.hostile&&p.life>0.).count();
        if count+2>HOSTILE_PHRASE_CAP112{b.motion112.kind=1;return;}
        let speed=(b.v.length()*1.04).max(28.);let dir=b.v.normalized_or_zero();
        for a in [-0.39,0.39]{
            let v=dir.rotated(a);let at=self.cap_end03(b.p,v,5.,2.);
            if !self.valid(at,2.)||at.distance_to(self.p)<39.{continue;}
            let prior=self.bullets.len();self.bullet(at,v,speed,b.damage*0.72,true,b.k);
            if self.bullets.len()>prior{let child=&mut self.bullets[prior];child.life=1.30;if b.variant==71{child.variant=71;}child.motion112=ShotMotion112{owner:m.owner,id:m.id,kind:2,turn:a.signum()*0.18,accel:0.,split:0.,curve:0.70};}
        }
        b.life=0.;
    }
    pub(super) fn boss_phrase_data112_impl(&self)->PackedFloat32Array{
        let s=self.boss_phrase112;
        PackedFloat32Array::from(&[s.id as f32,s.phase as f32,s.stage as f32,s.left,s.total,s.beat as f32,s.beats as f32,
            s.aim.x,s.aim.y,s.escape.x,s.escape.y,s.boss.x,s.boss.y,s.source.x,s.source.y,s.emitted as f32,s.serial as f32,s.skipped as f32,s.move_to.x,s.move_to.y][..])
    }
    pub(super) fn boss_shot_data112_impl(&self)->PackedFloat32Array{
        let mut v=vec![];
        for (i,b) in self.bullets.iter().enumerate(){let m=b.motion112;if b.hostile&&b.life>0.&&m.owner!=0{
            v.extend([i as f32,m.id as f32,m.kind as f32,m.turn,m.accel,m.split,m.owner as f32]);
        }}
        PackedFloat32Array::from(v.as_slice())
    }
}
