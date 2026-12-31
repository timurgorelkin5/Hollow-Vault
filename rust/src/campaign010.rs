//! Campaign world permutation and independent layout generation stream.
//! Every explicit i64 seed is replayable. UI previews order and selects a
//! different fresh seed if adjacent random campaigns start same biome.
const STEP010:u64=0x9E3779B97F4A7C15;
fn mix010(mut x:u64)->u64{
    x=(x^(x>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
    x=(x^(x>>27)).wrapping_mul(0x94D049BB133111EB);x^(x>>31)
}
struct PlanRng010(u64);
impl PlanRng010{
    fn next(&mut self)->u64{self.0=self.0.wrapping_add(STEP010);mix010(self.0)}
    fn choose(&mut self,n:usize)->usize{
        let n=n as u64;let threshold=n.wrapping_neg()%n;
        loop{let x=self.next();if x>=threshold{return (x%n) as usize;}}
    }
}
/// Five mythos biomes uniformly shuffled by rejection-sampled Fisher-Yates;
/// the final guardian biome9 remains final. No global or gameplay RNG reads.
pub(super) fn campaign_order010(seed:i64)->[i32;6]{
    let mut order=[4,5,6,7,8,9];
    let mut rng=PlanRng010((seed as u64)^0x4C8FD1C67F52E931);
    for i in (1..5).rev(){let j=rng.choose(i+1);order.swap(i,j);}
    order
}
/// A distinct reproducible RNG seed per actual level, independent of how many
/// earlier combat attacks, drops or UI previews used randomness. Xorshift in
/// VaultCore requires a nonzero state; do not OR every input with 1 (which
/// otherwise aliases adjacent even/odd user seeds).
pub(super) fn campaign_floor_seed010(seed:i64,floor:i32,biome:i32)->u64{
    let x=mix010((seed as u64)^0xE2B8D4AF19C5E72F
        ^ (floor as u64+1).wrapping_mul(0xD6E8FEB86659FD93)
        ^ (biome as u64+1).wrapping_mul(0x94D049BB133111EB));
    if x==0{0x36F32BBD126A9379}else{x}
}
#[cfg(test)]
mod tests{
    use super::*;
    use std::collections::HashSet;
    #[test]fn every_seed_is_permutation_and_chaos_final(){
        let mut first=[0usize;5];let mut layouts=HashSet::new();
        for seed in -20000i64..20000{
            let a=campaign_order010(seed);let mut b=a;b.sort();
            assert_eq!(b,[4,5,6,7,8,9]);assert_eq!(a[5],9);assert_eq!(a,campaign_order010(seed));
            first[(a[0]-4) as usize]+=1;
            for i in 0..6{let r=campaign_floor_seed010(seed,i as i32,a[i]);assert_ne!(r,0);assert!(layouts.insert(r));}
        }
        let lo=*first.iter().min().unwrap() as f32;let hi=*first.iter().max().unwrap() as f32;
        assert!(hi/lo<1.10,"first biome histogram {:?}",first);
        println!("40k permutations, 240k layout seeds unique, first histogram {:?}",first);
    }
    #[test]fn extreme_and_preview_reroll_seed_stability(){
        for seed in [i64::MIN,i64::MAX,-1,0,1]{let a=campaign_order010(seed);assert_eq!(a,campaign_order010(seed));for i in 0..6{assert_eq!(campaign_floor_seed010(seed,i,a[i as usize]),campaign_floor_seed010(seed,i,a[i as usize]));}}
        for previous in 4..9{
            for seed in -512i64..512{
                let mut next=seed;let mut n=0;
                while campaign_order010(next)[0]==previous{next=next.wrapping_add(1);n+=1;assert!(n<100);}
                assert_ne!(campaign_order010(next)[0],previous);assert_eq!(campaign_order010(next)[5],9);
            }
        }
    }
}
