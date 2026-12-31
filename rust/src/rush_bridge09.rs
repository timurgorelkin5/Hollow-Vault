use super::*;
use crate::boss_rush08::RushPhase08;

// Real neighboring cells on the original six-by-six dungeon grid. The existing
// doorway and manual corridor handle the route; no UI teleport to a fight.
pub(super) const RUSH_PREP09:usize=14;
pub(super) const RUSH_ARENA09:usize=15;
const CHESTS09:[[f32;2];3]=[[240.,145.],[320.,145.],[400.,145.]];
const INTERACT09:f32=30.;
pub(super) const ROLL_TIME09:f32=0.27;
const ROLL_DISTANCE09:f32=86.;

// Analytic position curve: RK/step-size independent, continuous acceleration
// then deceleration; average 318.5px/s, max 395px/s. The existing wall-aware
// move_at03 subdivides the displacement, no tunneling or snap teleport.
pub(super) fn roll_span09(before:f32, after:f32)->f32{
    let t0=(1.-before/ROLL_TIME09).clamp(0.,1.);
    let t1=(1.-after/ROLL_TIME09).clamp(0.,1.);
    let f=|u:f32|{let a=std::f32::consts::TAU;u-0.24*(a*u).sin()/a};
    (ROLL_DISTANCE09*(f(t1)-f(t0))).max(0.)
}

impl VaultCore {
    pub(super) fn generate_rush09(&mut self){
        debug_assert!(self.rush08.active()&&self.rush08.phase()==RushPhase08::Prep);
        self.floor=self.rush08.stage() as i32;
        let biome=self.rush08.biome().unwrap();
        let data=self.rush08.data();
        let ids=[data[6],data[8],data[10]];
        let rs=[data[7],data[9],data[11]];
        self.rooms=[None;36];self.crate_broken=[0;36];self.room=RUSH_PREP09;
        self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;self.dungeon_event=0;
        self.rooms[RUSH_PREP09]=Some(Room{kind:0,links:2,shape:0,cleared:true,visited:false,loot:false,depth:0,hidden:false,offers:ids,offer_rarity:rs,bought:0});
        // Unlike campaign floor order, the boss kind follows the *actual biome*
        // even when a Cosmic guardian appears first, or an old guardian last.
        self.rooms[RUSH_ARENA09]=Some(Room{kind:4,links:8,shape:if biome>=4{30+biome-4}else{0},cleared:false,visited:false,loot:false,depth:1,hidden:false,offers:[-1;3],offer_rarity:[0;3],bought:0});
        self.hp=self.max_hp;self.armor=3.;self.energy=100.;self.slot=0;
        self.fire_cd=0.;self.reload=0.;self.dash_cd=0.;self.dash_time=0.;self.dash_skill09=false;self.dash_v=Vector2::ZERO;self.skill_cd=0.;self.inv=0.;self.flash=0.;self.skill_fx=0.;self.combo=0;self.combo_time=0.;
        self.enter03(RUSH_PREP09,None);
    }

    pub(super) fn rush_prepare_access09(&self)->bool{
        self.rush08.active()&&self.rush08.phase()==RushPhase08::Prep&&self.room==RUSH_PREP09&&self.corridor_dir<0&&!self.dead&&!self.win
    }
    pub(super) fn choose_rush_weapon09(&mut self,chest:i32)->bool{
        if !self.rush_prepare_access09(){return false;}
        let Some(offer)=self.rush08.select_near(chest,[self.p.x,self.p.y],CHESTS09,INTERACT09) else{return false;};
        self.slot=0;self.equip_weapon03(0,offer.weapon,offer.rarity);
        self.dungeon_event=1;
        if let Some(r)=self.rooms[self.room].as_mut(){r.loot=true;r.bought=7;}
        true
    }
    pub(super) fn rush_chest_data09(&self)->PackedFloat32Array{
        if !self.rush_prepare_access09(){return PackedFloat32Array::new();}
        if let Some(data)=self.rush08.chest_data(CHESTS09){PackedFloat32Array::from(&data[..])}else{PackedFloat32Array::new()}
    }
    pub(super) fn rush_enter_allowed09(&self,target:usize)->bool{
        if !self.rush08.active(){return true;}
        if target==RUSH_PREP09{return self.rush08.phase()==RushPhase08::Prep&&self.room==RUSH_PREP09&&self.corridor_dir<0;}
        target==RUSH_ARENA09&&self.room==RUSH_PREP09&&self.corridor_dir==1&&self.rush08.can_enter_arena()
    }
    pub(super) fn rush_entered09(&mut self,room:usize){
        if self.rush08.active()&&room==RUSH_ARENA09{
            debug_assert!(self.rush08.can_enter_arena());
            if self.rush08.entered_arena(){
                // The optional chest, or the same existing starter/last-stage
                // weapon if no chest was opened. Restore that exact grade and
                // normal safe-room ammo/energy refill regardless of the choice.
                let (id,rank)=self.rush08.chosen().map(|w|(w.weapon,w.rarity))
                    .unwrap_or((self.weapon[0],self.rarity[0]));
                self.equip_weapon03(0,id,rank);self.fire_cd=0.;
                self.energy=100.;self.skill_cd=0.;self.dash_cd=0.;self.hp=self.max_hp;self.armor=3.;
            }
        }
    }
    pub(super) fn rush_cleared09(&mut self){
        if !self.rush08.active()||self.room!=RUSH_ARENA09||self.dead{return;}
        if self.rush08.boss_defeated(){
            self.cleared+=1;self.bullets.clear();self.hazards03.clear();self.cancel_ultimate07();
            if self.rush08.phase()==RushPhase08::Finished {self.win=true;}
        }
    }
    pub(super) fn rush_interact09(&mut self,choice:i32){
        self.dungeon_event=0;
        if self.dead||self.win||self.corridor_dir>=0{return;}
        if self.rush_prepare_access09(){self.choose_rush_weapon09(choice);return;}
        if choice==0&&self.room==RUSH_ARENA09&&self.unlocked&&self.p.distance_to(CENTER)<=58.&&self.rush08.can_advance(){
            if self.rush08.next_stage(){self.generate_rush09();}
        }
    }
    pub(super) fn rush_public_unlocked09(&self)->bool{
        if !self.rush08.active(){return self.unlocked;}
        if self.room==RUSH_PREP09{return self.rush08.can_enter_arena();}
        // After the boss falls, the center exit is active, but the left doorway
        // is not a return route; the UI has phase2 to distinguish the portal.
        self.unlocked
    }
}

#[cfg(test)]
mod tests{
    use super::*;
    #[test]fn roll_integrates_at_several_frame_rates(){
        for dt in [1./30.,1./60.,1./120.,0.035,0.0113]{
            let mut a=ROLL_TIME09;let mut distance=0.;let mut steps=0;
            while a>0.{let b=(a-dt).max(0.);let span=roll_span09(a,b);assert!(span>=0.);assert!(span/dt<=396.);distance+=span;a=b;steps+=1;assert!(steps<100);}
            assert!((distance-ROLL_DISTANCE09).abs()<0.001);
        }
    }
}
