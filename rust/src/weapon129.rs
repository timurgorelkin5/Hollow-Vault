//! Hollow Vault's fictional weapon roster. One authoritative data table for
//! statistics, rarity floor, ammo class, and charge duration; still uses the
//! original native damage, collision, ammunition, and shop systems.
pub(super) const MAX129:i32=50;
pub(super) fn rarity_floor129(id:i32)->i32{
    match id{
        0|1|2|3|4|5|16|21|27|34=>0,
        8|22|23|24|25|28|31|32|35|42=>1,
        6|7|10|11|13|18|26|29|30|33|36|37|38|39|40|43|45|46|48=>2,
        9|12|14|15|17|19|20|41|44|47|49|50=>3,
        _=>0,
    }
}
pub(super) fn actual_grade129(id:i32,rank:i32)->i32{rank.clamp(0,3).max(rarity_floor129(id))}
pub(super) fn weight129(id:i32)->usize{[9,5,3,1][rarity_floor129(id)as usize]}
pub(super) fn weight_sum129(ids:&[i32])->usize{ids.iter().map(|&id|weight129(id)).sum()}
pub(super) fn weighted_index129(ids:&[i32],roll:u64)->usize{
    assert!(!ids.is_empty());let mut n=(roll%weight_sum129(ids)as u64)as usize;
    for (i,&id) in ids.iter().enumerate(){let w=weight129(id);if n<w{return i;}n-=w;}
    unreachable!()
}
pub(super) fn mana_mag129(id:i32)->bool{matches!(id,30|37|39|40|41|43|44|45|47|48|50)}
pub(super) fn charge129(id:i32)->f32{
    match id{28=>0.75,45=>0.79,46=>0.84,47=>1.0,48=>0.68,49=>1.05,50=>1.10,_=>0.}
}
/// Structural single/double capacities stay true to their distinct reload;
/// regular magazines retain the game's existing rarity-size bonus.
pub(super) fn grade_mag129(id:i32)->bool{!matches!(id,33|35|46|49)}
#[derive(Clone,Copy,Debug)]
pub(super) struct Weapon129{
    pub damage:f32,pub rate:f32,pub speed:f32,pub cost:f32,pub mag:i32,pub reload:f32,pub crit:f32,
    pub pierce:u8,pub bounce:u8,pub chain:u8,pub frost:f32,pub range:f32,pub pellets:i32,pub life:f32,
}
pub(super) fn weapon129(id:i32)->Option<Weapon129>{
    // Numeric quantities below are logical pixels, time and game HP/mana,
    // purely fantastical, not physical equipment specifications.
    // damage, interval, velocity, mana, capacity, reload, crit, pierce,
    // ricochet, chain, slow, melee range, pellet count, lifetime.
    let a=match id{
        27=>(3.85,0.43,420.,0.,6,0.88,0.16,1,0,0,0.,0.,1,1.30),
        28=>(7.8,0.48,465.,0.,3,1.12,0.20,1,0,0,0.,0.,1,1.65),
        29=>(2.05,0.17,450.,0.,10,1.05,0.12,0,0,0,0.,0.,1,1.35),
        30=>(4.5,0.49,475.,2.8,5,1.03,0.17,2,0,0,0.18,0.,1,1.45),
        31=>(1.32,0.51,314.,0.,5,1.02,0.09,0,0,0,0.,0.,5,0.70),
        32=>(1.43,0.69,332.,0.,4,1.22,0.085,0,0,0,0.,0.,7,0.66),
        33=>(1.28,0.44,320.,0.,2,1.42,0.10,0,0,0,0.,0.,9,0.68),
        34=>(1.72,0.34,345.,0.,7,0.84,0.18,0,0,0,0.,0.,3,0.95),
        35=>(8.8,0.67,560.,0.,1,1.17,0.21,2,0,0,0.,0.,1,1.22),
        36=>(5.25,0.78,235.,0.,3,1.27,0.095,0,0,0,0.5,0.,1,1.40),
        37=>(4.85,0.57,292.,3.2,5,1.05,0.13,3,0,0,0.,0.,1,1.80),
        38=>(5.0,0.55,0.,0.,0,0.,0.14,0,0,0,0.12,80.,1,0.),
        39=>(3.65,0.47,252.,2.95,6,0.96,0.11,0,0,0,0.,0.,1,1.72),
        40=>(3.55,0.43,370.,2.7,6,1.02,0.16,0,3,0,0.,0.,1,2.1),
        41=>(4.8,0.66,245.,3.95,4,1.18,0.10,0,0,0,0.38,0.,1,1.33),
        42=>(1.35,0.12,525.,0.,16,1.18,0.07,0,0,0,0.,0.,1,1.10),
        43=>(4.15,0.54,205.,3.2,5,1.09,0.12,0,0,0,0.55,0.,1,2.10),
        44=>(6.2,0.65,710.,4.25,4,1.24,0.15,4,0,0,0.45,0.,1,1.0),
        45=>(9.0,0.53,315.,4.8,4,1.17,0.13,0,0,0,0.3,0.,1,1.48),
        46=>(10.9,0.56,570.,0.,2,1.39,0.14,4,0,0,0.,0.,1,1.38),
        47=>(10.5,0.60,285.,5.8,3,1.26,0.12,0,0,0,0.,0.,1,1.50),
        48=>(9.8,0.47,680.,4.25,3,1.24,0.27,3,0,0,0.,0.,1,1.24),
        49=>(13.8,0.64,750.,0.,2,1.48,0.16,5,0,0,0.,0.,1,1.18),
        50=>(3.5,0.79,352.,6.6,3,1.37,0.13,0,0,1,0.22,0.,5,1.38),
        _=>return None,
    };
    Some(Weapon129{damage:a.0,rate:a.1,speed:a.2,cost:a.3,mag:a.4,reload:a.5,crit:a.6,pierce:a.7,bounce:a.8,chain:a.9,frost:a.10,range:a.11,pellets:a.12,life:a.13})
}
pub(super) fn fan_angle129(id:i32,i:i32,n:i32)->f32{
    let off=i as f32-(n-1)as f32*0.5;
    match id{31=>off*0.13,32=>off*0.14,33=>off*0.11,34=>off*0.16,50=>off*0.20,_=>0.}
}
pub(super) fn muzzle_code129(id:i32)->i32{140+(id-27)}
pub(super) fn charge_code129(id:i32)->i32{164+(id-27)}
pub(super) fn impact_code129(id:i32)->i32{188+(id-27)}
pub(super) fn charged_power129(old:f32,duration:f32)->f32{(old/duration.max(0.001)).clamp(0.,1.)}
#[cfg(test)]
mod tests{
    use super::*;
    #[test]fn catalog_and_rare_floor(){
        for id in 0..=50{
            assert!((0..=3).contains(&rarity_floor129(id)));
            for r in 0..=3{assert!(actual_grade129(id,r)>=r&&actual_grade129(id,r)>=rarity_floor129(id));}
        }
        let ids=[0,8,6,9];let mut counts=[0;4];for n in 0..weight_sum129(&ids){counts[weighted_index129(&ids,n as u64)]+=1;}
        assert_eq!(counts,[9,5,3,1]);
        assert_eq!(IDS_FOR_TEST(),[0,1,2,3,4,5,16,21,27,34]);
    }
    fn IDS_FOR_TEST()->Vec<i32>{(0..=50).filter(|&id|rarity_floor129(id)==0).collect()}
    #[test]fn all_weapons_stats_charge_and_modes(){
        for id in 27..=50{
            let s=weapon129(id).unwrap();
            assert!(s.damage>0.&&s.rate>0.);
            if id==38{assert!(s.range>0.&&s.speed==0.&&s.mag==0&&s.cost==0.);}
            else{assert!(s.speed>0.&&s.mag>0&&s.reload>0.&&s.life>0.);}
            assert_eq!(mana_mag129(id),s.cost>0.);
            assert_eq!(charge129(id)>0.,matches!(id,28|45..=50));
            assert_eq!(charged_power129(99.,charge129(id)),1.);
        }
        assert!(!grade_mag129(33)&&!grade_mag129(35));assert_eq!(weapon129(33).unwrap().mag,2);
        assert!(weapon129(51).is_none());
    }
}

