//! Native 3-strike melee sequence. Weapon art observes one accepted action;
//! neither enemy hit count nor animation callbacks can advance the sequence.
pub(super) const IDS128:[i32;13]=[0,3,4,13,16,18,21,22,23,24,25,26,38];
const BASE_REACH128:[f32;13]=[43.,64.,35.,66.,49.45,58.,82.,63.,56.,48.,48.,76.,80.];
#[derive(Clone,Copy,Debug)]
pub(super) struct Strike128{
    pub stage:u8,pub code:i32,pub range:f32,pub half_angle:f32,pub aim_offset:f32,
    pub damage:f32,pub cadence:f32,pub lunge:f32,pub impulse_time:f32,
    pub cap:usize,pub falloff:f32,pub rim:bool,pub narrow:bool,
    pub guard_time:f32,pub guard_range:f32,pub guard_angle:f32,pub push_scale:f32,pub extra_slow:f32,
}
impl Strike128{
    pub fn cone(self)->f32{if self.half_angle>=180.{-1.01}else{self.half_angle.to_radians().cos()}}
    pub fn guard_cone(self)->f32{if self.guard_angle>=180.{-1.01}else{self.guard_angle.to_radians().cos()}}
    pub fn amount(self,dist:f32,range:f32,n:usize)->f32{
        let rim=if self.rim{0.72+0.46*(dist/range.max(0.01)).clamp(0.,1.)}else{1.};
        self.damage*rim*self.falloff.powi(n as i32)
    }
}
/// Stage-specific range and directional sector are authoritative. Original
/// weapon base stats, grade formula, resource usage and relic modifiers remain.
pub(super) fn profile128(id:i32,stage:u8,graded_reach:f32)->Option<Strike128>{
    let i=IDS128.iter().position(|&x|x==id)?;let k=stage.min(2)as usize;
    let reach=[[43.,45.,54.],[59.,54.,70.],[31.,35.,43.],[66.,72.,79.],[49.45,55.,61.],[58.,66.,67.],
               [66.,82.,95.],[60.,65.,70.],[53.,56.,61.],[42.,47.,58.],[45.,49.,60.],[72.,76.,81.],[70.,82.,100.]][i][k];
    let angle=[[75.,85.,40.],[110.,76.,180.],[66.,66.,105.],[80.,95.,180.],[82.,68.,34.],[90.,24.,180.],
               [12.,16.,13.],[90.,100.,180.],[40.,55.,70.],[10.,13.,13.],[60.,43.,105.],[100.,113.,180.],[75.,85.,18.]][i][k];
    let offset=[[0.13,-0.13,0.],[0.20,0.,0.],[0.17,-0.17,0.],[0.14,-0.14,0.],[0.10,-0.12,0.],[0.14,0.,0.],
                [0.,0.,0.],[0.16,-0.16,0.],[0.14,-0.18,0.],[0.,0.,0.],[0.14,0.,0.],[0.16,-0.16,0.],[0.14,-0.16,0.]][i][k];
    let damage=[[0.94,1.04,1.43],[0.88,0.95,1.20],[0.96,1.0,1.55],[0.96,1.02,1.42],[0.95,1.03,1.44],[1.,1.02,1.12],
                [0.91,1.04,1.18],[0.94,1.,1.18],[0.90,1.,1.30],[0.96,1.,1.22],[0.92,1.,1.20],[0.92,1.02,1.16],[0.94,1.03,1.22]][i][k];
    let cadence=[[0.91,0.98,1.11],[0.92,0.92,1.16],[0.91,0.94,1.15],[0.93,0.98,1.09],[0.92,0.99,1.09],[0.96,0.93,1.11],
                 [0.93,0.97,1.10],[0.92,0.97,1.11],[0.93,0.95,1.12],[0.94,0.90,1.16],[0.93,0.97,1.10],[0.93,0.97,1.10],[0.93,0.98,1.09]][i][k];
    let lunge=[[14.,16.,24.],[11.,14.,9.],[9.,11.,23.],[12.,14.,11.],[19.,21.,30.],[14.,22.,12.],
               [18.,26.,34.],[14.,15.,12.],[11.,12.,16.],[18.,21.,30.],[10.,11.,14.],[12.,14.,12.],[10.,12.,18.]][i][k];
    let it=[[0.14,0.15,0.19],[0.17,0.19,0.19],[0.09,0.10,0.14],[0.17,0.18,0.19],[0.15,0.16,0.21],[0.16,0.19,0.18],
            [0.16,0.18,0.21],[0.18,0.19,0.21],[0.17,0.18,0.20],[0.11,0.115,0.15],[0.15,0.16,0.20],[0.18,0.20,0.22],[0.15,0.17,0.20]][i][k];
    let max=usize::MAX;
    let cap=[[max,max,max],[max,max,max],[max,max,max],[max,max,max],[max,max,max],[max,3,max],
        [1,2,3],[max,max,max],[2,2,3],[1,1,1],[2,2,max],[max,max,max],[max,max,3]][i][k];
    let falloff=match id{21=>0.76,23=>0.72,25 if stage<2=>0.85,18 if stage==1=>0.85,38 if stage==2=>0.80,_=>1.};
    let guard_time=[[0.12,0.12,0.15],[0.14,0.14,0.20],[0.085,0.085,0.10],[0.13,0.14,0.19],[0.13,0.13,0.14],[0.14,0.13,0.21],
                    [0.095,0.115,0.14],[0.15,0.16,0.20],[0.10,0.11,0.145],[0.095,0.09,0.115],[0.12,0.13,0.18],[0.14,0.15,0.2],[0.12,0.14,0.15]][i][k];
    let guard_angle=[[75.,85.,50.],[95.,65.,180.],[66.,66.,95.],[80.,90.,180.],[82.,68.,44.],[90.,35.,180.],
                     [24.,26.,27.],[90.,100.,180.],[40.,55.,70.],[34.,34.,38.],[60.,43.,105.],[95.,105.,180.],[75.,85.,22.]][i][k];
    let extra=graded_reach-BASE_REACH128[i];
    let range=reach+extra.max(0.);
    let guard_range=(range*if id==21{0.86}else if id==26{0.88}else{1.}).max(1.);
    let push_scale=[[1.,1.,1.25],[0.9,1.20,1.70],[1.,1.,1.35],[1.,1.,1.8],[1.,1.,1.3],[1.,1.,1.35],
                    [1.,1.,1.25],[1.,1.,1.5],[1.,1.10,1.7],[1.,1.,1.10],[1.,1.15,1.5],[1.,1.,1.35],[1.,1.,1.]][i][k];
    let extra_slow=[[0.,0.,0.],[0.,0.10,0.22],[0.,0.,0.],[0.,0.,0.15],[0.,0.,0.],[0.,0.,0.],
                    [0.,0.,0.],[0.,0.,0.],[0.,0.,0.19],[0.,0.,0.],[0.,0.08,0.32],[0.,0.,0.10],[0.,0.08,0.16]][i][k];
    Some(Strike128{stage:k as u8,code:100+i as i32*3+k as i32,range,half_angle:angle,aim_offset:offset,damage,cadence,lunge,impulse_time:it,cap,falloff,rim:id==26,narrow:matches!(id,21|24)||id==18&&stage==1||id==38&&stage==2,guard_time,guard_range,guard_angle,push_scale,extra_slow})
}
#[derive(Clone, Debug)]
struct Ledger128 {serial:u32,left:f32,hits:Vec<u32>}
#[derive(Clone,Copy,Debug)]
pub(super) struct Action128 {
    pub serial:u32,pub weapon:i32,pub stage:u8,pub duration:f32,
    pub aim:[f32;2],pub origin:[f32;2],pub elapsed:f32,
}
pub(super) struct Combo128 {
    serial:u32,weapon:i32,next:u8,timeout:f32,active:Option<Action128>,
    pub capture:Option<u32>,ledgers:Vec<Ledger128>,
}
impl Default for Combo128{fn default()->Self{Self{serial:0,weapon:-1,next:0,timeout:0.,active:None,capture:None,ledgers:Vec::new()}}}
impl Combo128{
    pub fn stage(&self,weapon:i32)->u8{if self.weapon==weapon&&self.timeout>0.{self.next}else{0}}
    pub fn accept(&mut self,weapon:i32,duration:f32,aim:[f32;2],origin:[f32;2])->Action128 {
        let stage=self.stage(weapon);
        self.serial=self.serial.wrapping_add(1).max(1);
        let action=Action128{serial:self.serial,weapon,stage,duration,aim,origin,elapsed:0.};
        self.weapon=weapon;self.next=(stage+1)%3;self.timeout=duration+0.65;self.active=Some(action);
        self.ledgers.push(Ledger128{serial:self.serial,left:duration.max(0.75)+0.20,hits:Vec::new()});
        self.capture=Some(self.serial);
        action
    }
    pub fn tick(&mut self,d:f32){
        self.timeout=(self.timeout-d).max(0.);
        if let Some(a)=self.active.as_mut(){a.elapsed+=d;if a.elapsed>=a.duration{self.active=None;}}
        for x in self.ledgers.iter_mut(){x.left-=d;}
        self.ledgers.retain(|l|l.left>0.);
    }
    pub fn reset_sequence(&mut self){self.weapon=-1;self.next=0;self.timeout=0.;}
    pub fn reset(&mut self){self.reset_sequence();self.active=None;self.capture=None;}
    pub fn clear(&mut self){self.reset();self.ledgers.clear();}
    pub fn active(&self)->Option<Action128>{self.active}
    pub fn seen(&self,serial:u32,id:u32)->bool{
        self.ledgers.iter().find(|l|l.serial==serial).is_some_and(|l|l.hits.contains(&id))
    }
    pub fn captured(&self,id:u32)->bool{self.capture.is_some_and(|s|self.seen(s,id))}
    pub fn record(&mut self,serial:u32,id:u32)->bool{
        if let Some(l)=self.ledgers.iter_mut().find(|l|l.serial==serial){if l.hits.contains(&id){return false;}l.hits.push(id);}
        true
    }
}
pub(super) fn combo_wave128(tag:u8)->bool{matches!(tag,75..=78)}
#[cfg(test)]
mod tests{
    use super::*;
    #[test]fn sequential_missing_and_reset(){
        for id in IDS128{
            let mut s=Combo128::default();
            for expected in [0,1,2,0,1,2]{
                assert_eq!(s.stage(id),expected);
                let a=s.accept(id,0.45,[1.,0.],[42.,7.]);assert_eq!(a.stage,expected);
                assert_eq!(s.active().unwrap().elapsed,0.);
                // Never record a hit: acceptance itself advances combo.
                s.tick(0.46);
                assert!(s.active().is_none());
            }
            s.tick(2.0);assert_eq!(s.stage(id),0);
            s.accept(id,0.45,[1.,0.],[0.,0.]);s.reset();assert_eq!(s.stage(id),0);
            assert!(s.active().is_none());
        }
    }
    #[test]fn ledgers_prevent_multihit_even_overlapping_projectiles_and_action(){
        let mut s=Combo128::default();let a=s.accept(13,0.4,[1.,0.],[0.,0.]);
        assert!(s.record(a.serial,22));assert!(!s.record(a.serial,22));assert!(s.seen(a.serial,22));
        let b=s.accept(13,0.4,[1.,0.],[0.,0.]);assert!(s.record(b.serial,22));
        s.reset();assert!(!s.record(a.serial,22));assert!(s.record(a.serial,23));
        s.clear();assert!(!s.seen(a.serial,22));
        assert!(combo_wave128(75)&&combo_wave128(78)&&!combo_wave128(74)&&!combo_wave128(80));
    }
    #[test]fn profiles_unique_dps_balanced(){
        for (i,id) in IDS128.into_iter().enumerate(){
            let p=[0,1,2].map(|s|profile128(id,s,BASE_REACH128[i]).unwrap());
            assert_eq!(p.map(|s|s.code),[100+i as i32*3,101+i as i32*3,102+i as i32*3]);
            let speed=p.iter().map(|s|s.cadence).sum::<f32>();
            let dmg=p.iter().map(|s|s.damage).sum::<f32>();
            assert!((speed-3.).abs()<0.03);
            assert!((0.99..=1.20).contains(&(dmg/speed)),"DPS {} {}",id,dmg/speed);
            assert!(p[2].damage>=p[0].damage&&p[2].damage>=p[1].damage);
            for s in p{assert!(s.range>0.&&s.guard_range<=s.range&&s.lunge>0.);assert!((-1.02..=1.).contains(&s.cone()));}
            if id==21||id==24{assert!(p.iter().all(|s|s.narrow&&s.half_angle<20.));assert!(p[2].range>p[0].range);}
            if [3,13,18,22,26].contains(&id){assert_eq!(p[2].cone(),-1.01);}
        }
    }
}

