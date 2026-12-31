//! Six additional melee weapons. All IDs, damage, timing, rarity and contact
//! geometry are native; no renderer-owned hit or ammunition state.
//! This module is deliberately Godot-independent so the real geometry and
//! pool contracts can be tested even without a running game.
pub(super) const MAX_WEAPON126:i32=crate::weapon129::MAX129;
pub(super) fn is_melee126(id:i32)->bool{matches!(id,0|3|4|13|16|18|21..=26|38)}
pub(super) fn weapon_allowed126(id:i32,unlocks:u32)->bool{
    (0..=16).contains(&id)||((17..=20).contains(&id)&&unlocks&(1<<(id-17))!=0)||(21..=50).contains(&id)
}
pub(super) fn campaign_pool126(base:i32,unlocks:u32)->Vec<i32>{
    (0..base.clamp(1,17)).chain(17..=MAX_WEAPON126).filter(|&id|weapon_allowed126(id,unlocks)).collect()
}
#[derive(Clone,Copy,Debug)]
pub(super) struct MeleeSpec126{
    pub damage:f32,pub rate:f32,pub range:f32,pub crit:f32,
    pub slow:f32,pub cone:f32,pub targets:usize,pub lunge:f32,pub duration:f32,
    pub guard_time:f32,pub guard_range:f32,pub guard_cone:f32,
    pub push:f32,pub finish_damage:f32,pub finish_range:f32,pub finish_slow:f32,
    pub falloff:f32,pub rim:bool,
}
impl MeleeSpec126{
    pub(super) fn score(self,dist:f32,range:f32,contact_number:usize)->f32{
        let scale=if self.rim {
            // Different contact strength for inner shaft versus blade's sweet spot.
            let t=(dist/range.max(0.01)).clamp(0.,1.);
            0.72+0.46*t
        }else{1.};
        scale*self.falloff.powi(contact_number as i32)
    }
}
pub(super) fn melee_spec126(id:i32)->Option<MeleeSpec126>{
    // Half-angles: 16°,105°,50°,13°,58°,120°. Timings are intentionally
    // slower than the light blade unless a narrow single target compensates.
    let s=match id{
        21=>MeleeSpec126{damage:4.5,rate:0.51,range:82.,crit:0.14,slow:0.,cone:0.9612617,targets:3,lunge:26.,duration:0.18,guard_time:0.115,guard_range:70.,guard_cone:0.90,push:5.5,finish_damage:1.18,finish_range:7.,finish_slow:0.,falloff:0.76,rim:false},
        22=>MeleeSpec126{damage:6.2,rate:0.67,range:63.,crit:0.10,slow:0.,cone:-0.258819,targets:usize::MAX,lunge:15.,duration:0.19,guard_time:0.165,guard_range:63.,guard_cone:-0.258819,push:9.,finish_damage:1.19,finish_range:9.,finish_slow:0.,falloff:1.,rim:false},
        23=>MeleeSpec126{damage:7.0,rate:0.63,range:56.,crit:0.105,slow:0.25,cone:0.6427876,targets:2,lunge:12.,duration:0.18,guard_time:0.11,guard_range:51.,guard_cone:0.6427876,push:12.,finish_damage:1.30,finish_range:5.,finish_slow:0.19,falloff:0.72,rim:false},
        24=>MeleeSpec126{damage:2.15,rate:0.26,range:48.,crit:0.245,slow:0.,cone:0.9743701,targets:1,lunge:24.,duration:0.125,guard_time:0.10,guard_range:48.,guard_cone:0.83,push:3.,finish_damage:1.30,finish_range:7.,finish_slow:0.,falloff:1.,rim:false},
        25=>MeleeSpec126{damage:5.5,rate:0.56,range:48.,crit:0.10,slow:0.62,cone:0.5299193,targets:2,lunge:11.,duration:0.16,guard_time:0.13,guard_range:48.,guard_cone:0.5299193,push:13.,finish_damage:1.15,finish_range:4.,finish_slow:0.30,falloff:0.85,rim:false},
        26=>MeleeSpec126{damage:5.8,rate:0.69,range:76.,crit:0.13,slow:0.,cone:-0.5,targets:usize::MAX,lunge:14.,duration:0.20,guard_time:0.145,guard_range:66.,guard_cone:-0.28,push:7.,finish_damage:1.15,finish_range:6.,finish_slow:0.,falloff:1.,rim:true},
        _=>return None,
    };
    Some(s)
}
pub(super) fn grade_range126(id:i32,grade:i32)->f32{
    if grade<2{return 0.;}
    match id{21=>if grade>=3{11.}else{7.},22=>if grade>=3{10.}else{6.},23=>if grade>=3{8.}else{5.},24=>if grade>=3{7.}else{4.},25=>if grade>=3{7.}else{4.},26=>if grade>=3{10.}else{6.},38=>if grade>=3{12.}else{7.},_=>0.}
}
#[inline] fn dot(a:[f32;2],b:[f32;2])->f32{a[0]*b[0]+a[1]*b[1]}
#[inline] fn len(a:[f32;2])->f32{dot(a,a).sqrt()}
#[inline] fn sub(a:[f32;2],b:[f32;2])->[f32;2]{[a[0]-b[0],a[1]-b[1]]}
/// Continuous sector-versus-circle contact. Test the closest feasible ray
/// inside the arc and solve the exact near-surface hit; side grazes count,
/// even on giant bosses, but the center cannot be hit through walls.
pub(super) fn strike_contact126(origin:[f32;2],facing:[f32;2],target:[f32;2],radius:f32,range:f32,cone:f32)->Option<([f32;2],f32)>{
    if radius<0.||range<=0.||!(origin.iter().chain(facing.iter()).chain(target.iter()).all(|x|x.is_finite())&&radius.is_finite()&&range.is_finite()&&cone.is_finite()){return None;}
    let v=sub(target,origin);let d=len(v);
    let fl=len(facing);if fl<=0.0001{return None;}let f=[facing[0]/fl,facing[1]/fl];
    if d<=radius{return Some((origin,0.));}
    if d>range+radius{return None;}
    let c=dot(f,v)/d;
    let dir=if c>=cone{
        [v[0]/d,v[1]/d]
    }else{
        // If center is outside the arc, intersect the nearest arc boundary.
        // cross sign selects which boundary; a target directly behind wide
        // attack may contact either by its visible body edge only.
        let side=if f[0]*v[1]-f[1]*v[0]<0.{-1.}else{1.};
        let cos=cone.clamp(-1.,1.);
        let sin=(1.-cos*cos).max(0.).sqrt()*side;
        [f[0]*cos-f[1]*sin,f[1]*cos+f[0]*sin]
    };
    let along=dot(v,dir);let perp2=(d*d-along*along).max(0.);
    let r2=radius*radius;
    if along<0.||perp2>r2+0.0001{return None;}
    let t=(along-(r2-perp2).max(0.).sqrt()).max(0.);
    if t>range{return None;}
    Some(([origin[0]+dir[0]*t,origin[1]+dir[1]*t],t))
}
#[cfg(test)]
mod tests{
    use super::*;
    #[test] fn ids_and_unlocks(){
        for mask in 0..16 {
            let v=campaign_pool126(16,mask);
            assert!(!v.contains(&16));assert!(!v.contains(&51));
            for i in 0..=50{
                assert_eq!(v.contains(&i),i!=16&&weapon_allowed126(i,mask));
            }
            for i in 21..=26 {assert!(weapon_allowed126(i,mask)&&is_melee126(i));}
            assert!(!weapon_allowed126(51,mask)&&!weapon_allowed126(-1,mask));
        }
    }
    #[test] fn six_distinct_profiles(){
        let ids=[21,22,23,24,25,26];
        let s=ids.map(|id|melee_spec126(id).unwrap());
        assert_eq!(s.map(|x|x.range),[82.,63.,56.,48.,48.,76.]);
        assert_eq!(s.map(|x|x.rate),[0.51,0.67,0.63,0.26,0.56,0.69]);
        assert_eq!(s.map(|x|x.damage),[4.5,6.2,7.,2.15,5.5,5.8]);
        assert!(s[2].push>s[1].push&&s[4].slow>s[2].slow);
        assert!(s[0].targets>s[3].targets&&s[3].crit>s[0].crit);
        assert!(s[5].score(76.,76.,0)>s[5].score(32.,76.,0));
        assert!(s[0].score(30.,82.,0)>s[0].score(50.,82.,2));
        for x in s{assert!(x.guard_time<x.rate&&x.guard_range<=x.range&&x.lunge>0.&&x.duration<x.rate);}
        for id in ids{assert!(grade_range126(id,3)>grade_range126(id,2));}
        assert!(melee_spec126(0).is_none());
    }
    #[test]fn narrow_thrust_and_wide_cleave(){
        let o=[0.,0.];let f=[1.,0.];let spear=melee_spec126(21).unwrap();
        assert_eq!(strike_contact126(o,f,[86.,0.],6.,82.,spear.cone).unwrap().1,80.);
        assert!(strike_contact126(o,f,[55.,40.],4.,82.,spear.cone).is_none());
        assert!(strike_contact126(o,f,[-25.,0.],4.,82.,spear.cone).is_none());
        assert!(strike_contact126(o,f,[95.,0.],6.,82.,spear.cone).is_none());
        let sword=melee_spec126(22).unwrap();let scythe=melee_spec126(26).unwrap();
        assert!(strike_contact126(o,f,[0.,-50.],6.,63.,sword.cone).is_some());
        assert!(strike_contact126(o,f,[-50.,0.],6.,63.,sword.cone).is_none());
        assert!(strike_contact126(o,f,[-10.,46.],6.,63.,sword.cone).is_some());
        assert!(strike_contact126(o,f,[-23.,46.],6.,76.,scythe.cone).is_some());
        assert!(strike_contact126(o,f,[-23.,46.],3.,56.,melee_spec126(23).unwrap().cone).is_none());
    }
    #[test]fn boss_surface_and_side_graze(){
        let o=[0.,0.];let f=[1.,0.];let rapier=melee_spec126(24).unwrap();
        assert!(strike_contact126(o,f,[84.,0.],40.,48.,rapier.cone).is_some());
        assert!(strike_contact126(o,f,[95.,0.],40.,48.,rapier.cone).is_none());
        assert!(strike_contact126(o,f,[32.,13.],7.,48.,rapier.cone).is_some());
        assert!(strike_contact126(o,f,[32.,28.],5.,48.,rapier.cone).is_none());
        assert!(strike_contact126(o,[0.,0.],[8.,0.],2.,48.,rapier.cone).is_none());
        assert!(strike_contact126(o,f,[f32::NAN,0.],2.,48.,rapier.cone).is_none());
    }
    #[test]fn rotation_invariance_720(){
        for angle in 0..720 {let a=angle as f32*std::f32::consts::TAU/720.;
            let f=[a.cos(),a.sin()];let p=[f[0]*50.,f[1]*50.];
            let hit=strike_contact126([0.,0.],f,p,5.,50.,0.98).unwrap();
            assert!((hit.1-45.).abs()<0.00025);
        }
    }
}

