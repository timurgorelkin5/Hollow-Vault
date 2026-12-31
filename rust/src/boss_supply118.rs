//! Scarce, real arena pick-ups. Slow mana fallback only after depletion; never passive HP.
#[derive(Clone,Copy,Debug,Default)]
pub(super) struct BossSupply118{
    pub z:u32,pub elapsed:f32,pub mana:u8,pub hearts:u8,pub heal_wait:f32,pub mana_wait:f32,
    // Keep unavailable milestones distinct from physically spawned cores.
    // The existing read-only spawned-mana count is therefore unchanged.
    mana_unavailable120:u8,mana_blocked_slot120:Option<u8>,mana_blocked120:f32,
}
impl BossSupply118{
    pub(super) fn observe(&mut self,z:u32,d:f32){
        if self.z!=z{*self=Self{z,..Self::default()};}
        let d=d.clamp(0.,0.035);
        self.elapsed+=d;
        self.heal_wait=(self.heal_wait-d).max(0.);
        self.mana_wait=(self.mana_wait-d).max(0.);
    }
    pub(super) fn next_mana(&self,fraction:f32)->Option<u8>{
        let i=(self.mana|self.mana_unavailable120).count_ones() as usize;
        if i>=4||self.mana_wait>0.{return None;}
        (fraction<=[0.85,0.65,0.45,0.25][i]||self.elapsed>=[15.,35.,55.,75.][i]).then_some(i as u8)
    }
    pub(super) fn next_heart(&self,fraction:f32,missing:f32,heart_present:bool)->Option<u8>{
        let i=self.hearts.count_ones() as usize;
        if i>=1||self.heal_wait>0.||heart_present||missing<1.0{return None;}
        (fraction<=0.45||self.elapsed>=75.).then_some(0)
    }
    pub(super) fn clear_mana_block120(&mut self){self.mana_blocked_slot120=None;self.mana_blocked120=0.;}
    pub(super) fn commit_mana(&mut self,slot:u8){
        if slot<4{self.mana|=1<<slot;self.mana_wait=3.;self.clear_mana_block120();}
    }
    // A due core is retried normally. If geometry or a saturated drop cap
    // makes placement impossible for twelve consecutive simulation seconds,
    // retire only that due milestone. Never retire one while mana is present.
    // This avoids making a rare bad arena layout permanently spell-starved.
    pub(super) fn block_mana120(&mut self,slot:u8,d:f32,pickup_present:bool){
        if slot>=4||pickup_present{self.clear_mana_block120();return;}
        if self.mana_blocked_slot120!=Some(slot){self.clear_mana_block120();self.mana_blocked_slot120=Some(slot);}
        self.mana_blocked120+=d.clamp(0.,0.035);
        if self.mana_blocked120>=12.{
            self.mana_unavailable120|=1<<slot;self.mana_wait=3.;
            self.clear_mana_block120();
        }
    }
    pub(super) fn mana_exhausted120(&self)->bool{(self.mana|self.mana_unavailable120)&15==15}
    pub(super) fn arena_mana_rate120(&self,pickup_present:bool,power_relic:bool)->f32{
        if !self.mana_exhausted120()||pickup_present{0.}
        else if power_relic{7.5}else{6.0}
    }
    pub(super) fn commit_heart(&mut self,slot:u8){if slot==0{self.hearts|=1;self.heal_wait=75.;}}
}
#[cfg(test)]
mod tests{
    use super::*;
    #[test]fn thresholds_only_one_heart_and_four_mana(){
        let mut s=BossSupply118::default();s.observe(17,0.01);
        assert!(s.next_mana(1.).is_none());assert!(s.next_heart(1.,5.,false).is_none());
        for i in 0..4{let j=s.next_mana([0.85,0.65,0.45,0.25][i]).unwrap();assert_eq!(j,i as u8);s.commit_mana(j);s.mana_wait=0.;}
        assert!(s.next_mana(0.).is_none());
        assert!(s.next_heart(0.45,0.,false).is_none());
        assert!(s.next_heart(0.45,2.,true).is_none());
        assert!(s.next_heart(0.46,2.,false).is_none());
        assert_eq!(s.next_heart(0.45,2.,false),Some(0));s.commit_heart(0);
        assert!(s.next_heart(0.30,2.,false).is_none());s.heal_wait=0.;
        assert!(s.next_heart(0.30,2.,false).is_none());
        assert!(s.next_heart(0.,10.,false).is_none());
        s.observe(18,0.01);assert_eq!((s.mana,s.hearts),(0,0));assert!(s.next_heart(1.,5.,false).is_none());
    }
    #[test]fn long_fight_support_is_rare(){
        let mut s=BossSupply118::default();s.observe(1,0.01);s.elapsed=74.99;
        assert!(s.next_heart(1.,5.,false).is_none());s.elapsed=75.;assert_eq!(s.next_heart(1.,5.,false),Some(0));
        s.commit_heart(0);s.heal_wait=0.;s.elapsed=180.;assert!(s.next_heart(1.,5.,false).is_none());
        assert_eq!(s.next_mana(1.),Some(0));
    }
}
