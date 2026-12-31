//! Weapon exchange values are kept on the item, never inferred from slot.
// A mana magazine uses neither a physical reserve nor unlimited physical rounds.
// Keep its partially used magazine on the item, using a distinct sentinel.
pub(super) const MANA_MAG125:i32=-3;
pub(super) fn mana_mag125(id:i32)->bool{matches!(id,5|8|10|11|12|14|17)||crate::weapon129::mana_mag129(id)}
pub(super) fn mana_charge_capacity125(energy:f32,cost:f32,cap:i32)->i32{
    if !(energy.is_finite()&&cost.is_finite())||cost<=0.||energy<0.||cap<=0{return 0;}
    (((energy+0.001)/cost).floor() as i32).clamp(0,cap)
}
#[derive(Clone,Copy,Debug,PartialEq,Eq)]
pub(super) struct WeaponSnapshot124{
    pub id:i32,pub rank:i32,pub mag:i32,pub reserve:i32,pub cap:i32,
}
impl WeaponSnapshot124{
    pub(super) fn fresh(id:i32,rank:i32,mag:i32)->Self{
        let mag=mag.max(0);
        let (reserve,cap)=if mana_mag125(id)&&mag>0{(MANA_MAG125,MANA_MAG125)}else if mag>0{(mag*3,mag*5)}else{(-2,-2)};
        Self{id,rank:rank.clamp(0,3),mag,reserve,cap}
    }
    pub(super) fn mode(self)->i32{
        if self.id<0{0}else if self.reserve==MANA_MAG125{4}else if self.reserve==-1{2}else if self.reserve>=0{3}else{1}
    }
}
#[derive(Clone,Copy,Debug,PartialEq)]
pub(super) struct GroundWeapon124{
    pub token:u32,pub room:usize,pub branch:bool,pub p:[f32;2],pub weapon:WeaponSnapshot124,
}
// A free slot is preferred, except identical weapon IDs never coexist in two
// hands. A purchase can upgrade the active copy; deliberate ground exchange
// can replace the active copy even with a lower rank/partly used magazine.
pub(super) fn slot_for124(held:[WeaponSnapshot124;2],active:usize,incoming:WeaponSnapshot124,deliberate:bool)->Option<usize>{
    let active=active.min(1);let other=1-active;
    if incoming.id<0||held[other].id==incoming.id{return None;}
    if held[active].id==incoming.id{
        return (deliberate||incoming.rank>held[active].rank).then_some(active);
    }
    if held[active].id<0{Some(active)}else if held[other].id<0{Some(other)}else{Some(active)}
}
pub(super) fn finite_ammo_slot124(held:[WeaponSnapshot124;2],active:usize)->Option<usize>{
    let active=active.min(1);
    let useful=|w:WeaponSnapshot124|w.mode()==3&&w.reserve<w.cap;
    if useful(held[active]){Some(active)}else if useful(held[1-active]){Some(1-active)}else{None}
}
pub(super) fn refill124(w:WeaponSnapshot124,magazines:i32,mag_size:i32)->WeaponSnapshot124{
    if w.mode()!=3||magazines<=0{return w;}
    let delta=mag_size.max(0).saturating_mul(magazines).min((w.cap-w.reserve).max(0));
    WeaponSnapshot124{reserve:w.reserve+delta,..w}
}


#[cfg(test)]
mod reload125_tests{
    use super::*;
    #[test] fn exact_mana_modes_survive_exchange_without_physical_pickups(){
        for id in 0..21{
            let mag=if matches!(id,0|3|4|13|15|16|18){0}else{5};
            let mut item=WeaponSnapshot124::fresh(id,2,mag);item.mag=(mag-2).max(0);
            if mana_mag125(id){assert_eq!(item.mode(),4);assert_eq!(item.reserve,MANA_MAG125);assert_eq!(item.cap,MANA_MAG125);assert_eq!(refill124(item,2,mag),item);}
            else if mag>0{assert_eq!(item.mode(),3);assert_eq!(item.reserve,mag*3);}
            else{assert_eq!(item.mode(),1);assert_eq!(item.reserve,-2);}
            let empty=WeaponSnapshot124::fresh(-1,0,0);
            let slot=slot_for124([empty,empty],0,item,true).unwrap();assert_eq!(slot,0);
            if item.mode()==4{assert_eq!(finite_ammo_slot124([item,empty],0),None);}
        }
    }
    #[test] fn affordable_partial_mana_charges_and_invalid_values(){
        for (cost,cap) in [(3.1,6),(3.5,7),(4.7,5),(3.4,5),(5.7,4),(4.2,5),(3.8,6)]{
            assert_eq!(mana_charge_capacity125(0.,cost,cap),0);
            assert_eq!(mana_charge_capacity125(cost-0.01,cost,cap),0);
            assert_eq!(mana_charge_capacity125(cost,cost,cap),1);
            for i in 1..=cap {assert_eq!(mana_charge_capacity125(cost*i as f32,cost,cap),i);}
            assert_eq!(mana_charge_capacity125(100.,cost,cap),cap);
        }
        assert_eq!(mana_charge_capacity125(f32::NAN,3.,6),0);
        assert_eq!(mana_charge_capacity125(100.,0.,6),0);
    }
}
