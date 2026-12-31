//! Boss Rush mode state, isolated from the campaign and game RNG.
//! No Godot dependencies and no assumptions about VaultCore/Room fields.
//! Adapter must call transition methods only after authoritative world events.

pub(super) const RUSH_TOTAL08: usize = 6;
const OFFER_COUNT08: usize = 3;
const WEAPON_COUNT08: i32 = 51;
const MELEE08: [i32; 12] = [0, 3, 4, 13, 18, 21, 22, 23, 24, 25, 26, 38];
// 16 is Kain's personal starter. The four discoverable 0.11 weapons
// respect the same persistent unlock bitmask as the campaign.
fn allowed08(id:i32,unlocks:u32)->bool{
    (0..16).contains(&id)||((17..=20).contains(&id)&&unlocks&(1<<(id-17))!=0)||(21..=50).contains(&id)
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
#[repr(i32)]
pub(super) enum RushPhase08 {
    Prep = 0,
    Arena = 1,
    Cleared = 2,
    Finished = 3,
    Dead = 4,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub(super) struct RushOffer08 {
    pub(super) weapon: i32,
    pub(super) rarity: i32,
}
impl RushOffer08 {
    const EMPTY: Self = Self { weapon: -1, rarity: -1 };
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub(super) struct BossRush08 {
    enabled: bool,
    seed: u64,
    order: [i32; RUSH_TOTAL08],
    stage: usize,
    phase: RushPhase08,
    selected: i32,
    offers: [RushOffer08; OFFER_COUNT08],
    unlocks: u32,
    shown: [u8; WEAPON_COUNT08 as usize],
    previous: [i32; OFFER_COUNT08],
}

impl Default for BossRush08 {
    fn default() -> Self {
        Self {
            enabled: false,
            seed: 0,
            order: [4, 5, 6, 7, 8, 9],
            stage: 0,
            phase: RushPhase08::Prep,
            selected: -1,
            offers: [RushOffer08::EMPTY; OFFER_COUNT08],
            unlocks: 0,
            shown: [0; WEAPON_COUNT08 as usize],
            previous: [-1; OFFER_COUNT08],
        }
    }
}

// SplitMix64. Never consumes the campaign's random stream. Rejection sampling
// avoids modulo bias, including in the Fisher-Yates shuffle and chest rolls.
struct RushRng08(u64);
impl RushRng08 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9E3779B97F4A7C15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58476D1CE4E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D049BB133111EB);
        z ^ (z >> 31)
    }
    fn bounded(&mut self, n: usize) -> usize {
        assert!(n > 0);
        let n = n as u64;
        let threshold = n.wrapping_neg() % n;
        loop {
            let x = self.next();
            if x >= threshold { return (x % n) as usize; }
        }
    }
    fn shuffle<T>(&mut self, a: &mut [T]) {
        for i in (1..a.len()).rev() {
            let j = self.bounded(i + 1);
            a.swap(i, j);
        }
    }
}

// Pick uniformly from the least-shown eligible IDs, never a fixed
// biome anchor. Guaranteed melee/ranged choice plus a wild third offer.
// Avoid every weapon from the preceding room (including after a death).
// The least-shown deck promotes discoveries across the six stages.
fn choose_unique08(rng:&mut RushRng08,unlocks:u32,shown:&[u8;WEAPON_COUNT08 as usize],previous:&[i32],used:&[i32],role:i32)->i32{
    let mut valid=[-1i32; WEAPON_COUNT08 as usize];
    let mut count=0usize;
    let mut minimum=u8::MAX;
    for id in 0..WEAPON_COUNT08{
        if !allowed08(id,unlocks)||previous.contains(&id)||used.contains(&id){continue;}
        let melee=MELEE08.contains(&id);
        if role==0&&!melee||role==1&&melee{continue;}
        let appearances=shown[id as usize];
        if appearances<minimum{minimum=appearances;count=0;}
        if appearances==minimum{valid[count]=id;count+=1;}
    }
    assert!(count>0,"boss rush weapon offer pool is empty");
    let weights=crate::weapon129::weight_sum129(&valid[..count]);
    valid[crate::weapon129::weighted_index129(&valid[..count],rng.bounded(weights)as u64)]
}

fn make_offers08(seed:u64,stage:usize,biome:i32,unlocks:u32,shown:&mut[u8;WEAPON_COUNT08 as usize],previous:&[i32;OFFER_COUNT08])->[RushOffer08;OFFER_COUNT08]{
    let mut rng=RushRng08(seed^0xD36AB8114AF92E57
        ^(stage as u64).wrapping_mul(0x9E3779B97F4A7C15)
        ^(biome as u64).wrapping_mul(0x94D049BB133111EB));
    let melee=choose_unique08(&mut rng,unlocks,shown,previous,&[],0);
    let ranged=choose_unique08(&mut rng,unlocks,shown,previous,&[melee],1);
    let extra=choose_unique08(&mut rng,unlocks,shown,previous,&[melee,ranged],2);
    let mut weapons=[melee,ranged,extra];
    for id in weapons{shown[id as usize]=shown[id as usize].saturating_add(1);}
    rng.shuffle(&mut weapons);
    let base=((stage*9/(RUSH_TOTAL08-1)/3) as i32).min(3);
    let mut rarities=[base,base,(base+1).min(3)];
    rng.shuffle(&mut rarities);
    core::array::from_fn(|i|RushOffer08{weapon:weapons[i],rarity:crate::weapon129::actual_grade129(weapons[i],rarities[i])})
}

impl BossRush08 {
    /// A completely new run. On death pass the actual failed-biome ID; the
    /// first new boss is guaranteed different, even if the RNG seed repeats.
    #[cfg(test)]
    pub(super) fn start(seed:i64,excluded_biome:Option<i32>)->Self{
        Self::start_with_unlocks(seed,excluded_biome,0)
    }
    pub(super) fn start_with_unlocks(seed:i64,excluded_biome:Option<i32>,unlocks:u32)->Self{
        Self::start_with_prior(seed,excluded_biome,unlocks,[-1;OFFER_COUNT08])
    }
    fn start_with_prior(seed:i64,excluded_biome:Option<i32>,unlocks:u32,previous:[i32;OFFER_COUNT08])->Self{
        let seed = seed as u64;
        let mut rng = RushRng08(seed ^ 0xA61C23F4B9D8750D);
        let mut order = [4, 5, 6, 7, 8, 9];
        rng.shuffle(&mut order);
        if let Some(excluded) = excluded_biome {
            if order[0] == excluded {
                let other = 1 + rng.bounded(RUSH_TOTAL08 - 1);
                order.swap(0, other);
            }
        }
        let mut result = Self { enabled:true,seed,order,unlocks,previous,..Self::default() };
        result.prepare();
        result
    }

    pub(super) fn mode(&self) -> i32 { self.enabled as i32 }
    pub(super) fn active(&self) -> bool { self.enabled }
    pub(super) fn stage(&self) -> usize { self.stage }
    pub(super) fn phase(&self) -> RushPhase08 { self.phase }
    pub(super) fn biome(&self) -> Option<i32> {
        if self.enabled { Some(self.order[self.stage]) } else { None }
    }
    pub(super) fn order(&self) -> [i32; RUSH_TOTAL08] { self.order }
    pub(super) fn chosen(&self) -> Option<RushOffer08> {
        if self.enabled && (0..OFFER_COUNT08 as i32).contains(&self.selected) {
            Some(self.offers[self.selected as usize])
        } else { None }
    }

    fn prepare(&mut self) {
        self.phase = RushPhase08::Prep;
        self.selected = -1;
        self.offers=make_offers08(self.seed,self.stage,self.order[self.stage],self.unlocks,&mut self.shown,&self.previous);
        self.previous=self.offers.map(|o|o.weapon);
    }

    /// Query before granting equipment. Invalid choice, campaign, battle,
    /// a previously opened chest and terminal states cannot grant anything.
    pub(super) fn candidate(&self, chest: i32) -> Option<RushOffer08> {
        if self.enabled && self.phase == RushPhase08::Prep && self.selected == -1
            && (0..OFFER_COUNT08 as i32).contains(&chest) {
            Some(self.offers[chest as usize])
        } else { None }
    }

    /// Consume the one-choice allowance; the engine should immediately equip
    /// the returned validated item through its real equip_weapon03 method.
    pub(super) fn select(&mut self, chest: i32) -> Option<RushOffer08> {
        let offer = self.candidate(chest)?;
        self.selected = chest;
        Some(offer)
    }

    /// Gameplay-facing selection. Use the same validated logical positions
    /// passed to chest_data for drawing and the live player position from core.
    /// A UI call from across the room or a nonfinite coordinate cannot equip.
    pub(super) fn select_near(&mut self, chest: i32, player: [f32; 2],
                               positions: [[f32; 2]; OFFER_COUNT08], radius: f32)
                               -> Option<RushOffer08> {
        self.candidate(chest)?;
        let at = positions[chest as usize];
        if !radius.is_finite() || radius <= 0.0 || !player[0].is_finite()
            || !player[1].is_finite() || !at[0].is_finite() || !at[1].is_finite() {
            return None;
        }
        let dx = player[0] - at[0];
        let dy = player[1] - at[1];
        if !dx.is_finite() || !dy.is_finite() || dx.hypot(dy) > radius { return None; }
        self.select(chest)
    }

    /// Current prep-room chest display, using the exact same three positions
    /// as select_near. Empty outside prep. [x,y,weapon,rarity,status] x 3.
    /// status=0 available, 1 selected, 2 locked because another was selected.
    pub(super) fn chest_data(&self, positions: [[f32; 2]; OFFER_COUNT08])
                             -> Option<[f32; OFFER_COUNT08 * 5]> {
        if !self.enabled || self.phase != RushPhase08::Prep { return None; }
        if positions.iter().flatten().any(|a| !a.is_finite()) { return None; }
        let mut a = [0.0; OFFER_COUNT08 * 5];
        for (i, offer) in self.offers.iter().enumerate() {
            let j = i * 5;
            a[j] = positions[i][0];
            a[j+1] = positions[i][1];
            a[j+2] = offer.weapon as f32;
            a[j+3] = offer.rarity as f32;
            a[j+4] = if self.selected == -1 { 0.0 } else if self.selected == i as i32 { 1.0 } else { 2.0 };
        }
        Some(a)
    }

    /// Used when validating both the physical doorway/corridor and any shortcut.
    pub(super) fn can_enter_arena(&self) -> bool {
        // Opening a preparation chest is optional: the currently held
        // weapon is a valid entry loadout, including the personal starter.
        self.enabled && self.phase == RushPhase08::Prep
    }
    /// Call once after the actual arena-entry operation has succeeded.
    pub(super) fn entered_arena(&mut self) -> bool {
        if !self.can_enter_arena() { return false; }
        self.phase = RushPhase08::Arena;
        true
    }

    /// Call only after the actual live arena's authoritative boss clear. Never
    /// infer a kill from an empty enemy vector during generation or room entry.
    pub(super) fn boss_defeated(&mut self) -> bool {
        if !self.enabled || self.phase != RushPhase08::Arena { return false; }
        self.phase = if self.stage + 1 == RUSH_TOTAL08 {
            RushPhase08::Finished
        } else {
            RushPhase08::Cleared
        };
        true
    }
    pub(super) fn can_advance(&self) -> bool {
        self.enabled && self.phase == RushPhase08::Cleared && self.stage + 1 < RUSH_TOTAL08
    }
    /// Call when the victory exit is actually taken, not while merely drawing
    /// the portal. The final arena never produces an out-of-range floor index.
    pub(super) fn next_stage(&mut self) -> bool {
        if !self.can_advance() { return false; }
        self.stage += 1;
        self.prepare();
        true
    }

    pub(super) fn died(&mut self) -> bool {
        if !self.enabled || matches!(self.phase, RushPhase08::Dead | RushPhase08::Finished) {
            return false;
        }
        self.phase = RushPhase08::Dead;
        true
    }
    /// Prefer the live finished/failed run's boss identity over a stale UI
    /// argument. UI supplies its previously observed biome only as fallback.
    #[cfg(test)]
    pub(super) fn restart(&self,new_seed:i64,provided_previous:i32)->Self{
        self.restart_with_unlocks(new_seed,provided_previous,self.unlocks)
    }
    pub(super) fn restart_with_unlocks(&self,new_seed:i64,provided_previous:i32,unlocks:u32)->Self{
        let excluded = if self.enabled {
            self.biome()
        } else if (4..=9).contains(&provided_previous) {
            Some(provided_previous)
        } else { None };
        Self::start_with_prior(new_seed,excluded,unlocks,if self.enabled{self.previous}else{[-1;OFFER_COUNT08]})
    }

    /// Godot bridge maps directly to PackedInt32Array. Keep these indices stable.
    /// [mode, stage0, total, phase, chosenChest, actualBiome, w0,r0,w1,r1,w2,r2]
    pub(super) fn data(&self) -> [i32; 12] {
        if !self.enabled { return [0, -1, 0, 0, -1, -1, -1, -1, -1, -1, -1, -1]; }
        let mut a = [0; 12];
        a[0] = 1;
        a[1] = self.stage as i32;
        a[2] = RUSH_TOTAL08 as i32;
        a[3] = self.phase as i32;
        a[4] = self.selected;
        a[5] = self.order[self.stage];
        for (i, offer) in self.offers.iter().enumerate() {
            a[6 + i * 2] = offer.weapon;
            a[7 + i * 2] = offer.rarity;
        }
        a
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn verify_offers(r: &BossRush08) {
        let d = r.data();
        let ids = [d[6], d[8], d[10]];
        assert!(ids.iter().all(|&w| allowed08(w,r.unlocks)));
        assert!(ids[0] != ids[1] && ids[1] != ids[2] && ids[0] != ids[2]);
        assert!(ids.iter().any(|w| MELEE08.contains(w)));
        assert!(ids.iter().any(|w| !MELEE08.contains(w)));
        for r in [d[7], d[9], d[11]] {
            assert!((0..4).contains(&r));
            assert!(r >= (d[1] / 3).min(3));
        }
    }

    #[test]
    fn inactive_cannot_modify_campaign() {
        let mut r = BossRush08::default();
        let before = r.clone();
        assert_eq!(r.mode(), 0);
        assert_eq!(r.biome(), None);
        assert_eq!(r.data()[0], 0);
        assert_eq!(r.select(0), None);
        assert!(!r.entered_arena());
        assert!(!r.boss_defeated());
        assert!(!r.next_stage());
        assert!(!r.died());
        assert_eq!(r, before);
    }

    #[test]
    fn reference_fixture_vectors() {
        let r = BossRush08::start(0, None);
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
        let r = BossRush08::start(1, None);
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
        let r = BossRush08::start(-1, None);
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
        let r = BossRush08::start(4, Some(5));
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
        let r = BossRush08::start(i64::MIN, Some(9));
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
        let r = BossRush08::start(i64::MAX, Some(0));
        let mut sorted=r.order(); sorted.sort_unstable(); assert_eq!(sorted,[4,5,6,7,8,9]);
        verify_offers(&r);
    }

    #[test]
    fn deterministic_no_duplicates_and_new_boss_after_death() {
        for s in [-9223372036854775808i64, -1, 0, 1, 9223372036854775807] {
            assert_eq!(BossRush08::start(s, None), BossRush08::start(s, None));
        }
        for seed in -512i64..512 {
            let original = BossRush08::start(seed, None);
            let mut sorted = original.order(); sorted.sort_unstable();
            assert_eq!(sorted, [4, 5, 6, 7, 8, 9]);
            verify_offers(&original);
            for previous in 4..10 {
                let r = BossRush08::start(seed, Some(previous));
                assert_ne!(r.biome(), Some(previous));
                let mut sorted = r.order(); sorted.sort_unstable();
                assert_eq!(sorted, [4, 5, 6, 7, 8, 9]);
                verify_offers(&r);
            }
        }
    }

    #[test]
    fn all_six_progressions_and_no_bypass() {
        for seed in 0..64 {
            let mut r = BossRush08::start(seed, None);
            let fixed_order = r.order();
            let mut last=[-1;3];
            for stage in 0..RUSH_TOTAL08 {
                assert!(r.active()); assert_eq!(r.stage(), stage);
                assert_eq!(r.biome(), Some(fixed_order[stage]));
                assert_eq!(r.phase(), RushPhase08::Prep);
                assert_eq!(r.data()[4], -1);
                verify_offers(&r);
                let current=r.offers.map(|o|o.weapon);
                assert!(current.iter().all(|w|!last.contains(w)));
                last=current;
                assert_eq!(r.select(-1), None); assert_eq!(r.select(3), None);
                assert!(r.can_enter_arena()); assert!(!r.boss_defeated()); assert!(!r.next_stage());
                if (seed as usize + stage) % 2 == 0 {
                    let slot = (stage % 3) as i32;
                    let offered = r.candidate(slot).unwrap();
                    assert_eq!(r.select(slot), Some(offered));
                    assert_eq!(r.chosen(), Some(offered));
                    assert_eq!(r.data()[4], slot);
                    for i in 0..3 { assert_eq!(r.select(i), None); }
                } else {
                    assert_eq!(r.chosen(),None);
                    assert_eq!(r.data()[4],-1);
                }
                assert!(r.can_enter_arena()); assert!(r.entered_arena());
                assert_eq!(r.phase(), RushPhase08::Arena);
                for i in 0..3 { assert_eq!(r.select(i), None); }
                assert!(!r.entered_arena()); assert!(!r.next_stage());
                assert!(r.boss_defeated()); assert!(!r.boss_defeated());
                if stage + 1 == RUSH_TOTAL08 {
                    assert_eq!(r.phase(), RushPhase08::Finished);
                    assert!(!r.next_stage()); assert!(!r.died());
                } else {
                    assert_eq!(r.phase(), RushPhase08::Cleared);
                    assert!(r.next_stage());
                    assert!(!r.next_stage());
                }
            }
            assert_eq!(r.stage(), RUSH_TOTAL08-1);
        }
    }

    #[test]
    fn chest_truthful_positions_and_nearby_selection() {
        let pos = [[60.0,90.0],[110.0,90.0],[160.0,90.0]];
        let mut r = BossRush08::start(8, None);
        let data = r.chest_data(pos).unwrap();
        assert_eq!([data[0],data[1]], pos[0]);
        assert_eq!([data[5],data[6]], pos[1]);
        assert_eq!([data[10],data[11]], pos[2]);
        assert_eq!([data[4],data[9],data[14]], [0.0;3]);
        assert_eq!(r.select_near(0,[200.0,90.0],pos,24.0),None);
        assert_eq!(r.select_near(1,[f32::NAN,90.0],pos,24.0),None);
        assert_eq!(r.select_near(-1,[110.0,90.0],pos,24.0),None);
        assert_eq!(r.select_near(1,[110.0,90.0],pos,0.0),None);
        assert_eq!(r.select_near(1,[110.0,90.0],pos,f32::INFINITY),None);
        assert_eq!(r.select_near(1,[134.01,90.0],pos,24.0),None);
        let offered = r.candidate(1).unwrap();
        assert_eq!(r.select_near(1,[134.0,90.0],pos,24.0),Some(offered));
        assert_eq!(r.select_near(0,pos[0],pos,24.0),None);
        let data = r.chest_data(pos).unwrap();
        assert_eq!([data[4],data[9],data[14]], [2.0,1.0,2.0]);
        assert!(r.entered_arena());
        assert_eq!(r.chest_data(pos),None);
    }

    #[test]
    fn actual_death_full_reset_even_same_seed_and_stale_ui() {
        let mut r = BossRush08::start(4, None);
        for _ in 0..3 {
            r.select(0).unwrap(); assert!(r.entered_arena());
            assert!(r.boss_defeated()); assert!(r.next_stage());
        }
        r.select(1).unwrap(); assert!(r.entered_arena());
        let failed = r.biome().unwrap();
        assert!(r.died()); assert!(!r.died());
        assert!(!r.next_stage()); assert!(!r.boss_defeated());
        assert!(!r.entered_arena()); assert_eq!(r.select(1), None);
        let fresh = r.restart(4, (failed + 1) % 10);
        assert_eq!(fresh.phase(), RushPhase08::Prep);
        assert_eq!(fresh.stage(), 0); assert_eq!(fresh.chosen(), None);
        assert_ne!(fresh.biome(), Some(failed));
        assert_eq!(fresh.data()[4], -1);
        verify_offers(&fresh);
        assert!(fresh.offers.iter().all(|o|!r.previous.contains(&o.weapon)));
    }
    #[test]
    fn coverage_all_biomes_and_unlocked_deck(){
        for mask in 0..16 {
            let mut seen=[[false;WEAPON_COUNT08 as usize];10];
            for seed in 0..1024 {
                let mut r=BossRush08::start_with_unlocks(seed,None,mask);
                let mut last=[-1;3];
                for stage in 0..RUSH_TOTAL08 {
                    verify_offers(&r);
                    let ids=r.offers.map(|o|o.weapon);
                    assert!(ids.iter().all(|w|!last.contains(w)));
                    for &id in &ids{seen[r.biome().unwrap() as usize][id as usize]=true;}
                    last=ids;
                    r.select(0).unwrap();
                    assert!(r.entered_arena());
                    assert!(r.boss_defeated());
                    if stage+1<RUSH_TOTAL08{assert!(r.next_stage());}
                }
            }
            for biome in &seen[4..10]{
                for id in 0..WEAPON_COUNT08{assert_eq!(biome[id as usize],allowed08(id,mask),"mask {mask} id {id}");}
            }
        }
    }
}
