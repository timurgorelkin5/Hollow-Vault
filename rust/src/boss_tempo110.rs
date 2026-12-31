// Original tactical encounter pacing. Existing 0.10.2 hazard IDs, exact
// motion/geometry, damage coefficients and HP remain untouched. This module
// selects and spaces complete native attacks, never invents fake collisions.
#[derive(Clone,Copy)]
pub(super) struct BossTempo110{
    z:u32,phase:i32,remaining:u16,last:i32,category:i32,count:u32,since_signature:u8,since_phrase:u8,since_music:u8,
    pressure_wait:f32,blocked:u32,mode:i32,overlaps:u32,recovery:f32,side:f32,
    budget:f32,budget_time:f32,budget_z:u32,last_raw:f32,last_allowed:f32,limited:u32,
}
impl Default for BossTempo110{
    fn default()->Self{Self{z:0,phase:-1,remaining:0,last:-1,category:-1,count:0,since_signature:0,since_phrase:0,since_music:0,
        pressure_wait:0.,blocked:0,mode:0,overlaps:0,recovery:0.,side:1.,
        budget:0.,budget_time:0.,budget_z:0,last_raw:0.,last_allowed:0.,limited:0}}
}
// Unique old attacks for each phase plus its new 45..64 signature in the last
// slot. No new damage ids. 0.10.2 selected a fixed repeating sequence, often
// duplicated one old attack while standing far outside its actual reach.
fn patterns110(b:i32,p:i32)->&'static [i32]{
    match (b,p){
        (0,0)=>&[100,101,102,1100,1120],(0,_)=>&[104,105,100,102,1101,1121],
        (1,0)=>&[200,201,202,1102,1122],(1,_)=>&[203,204,205,202,1103,1123],
        (2,0)=>&[300,301,302,303,1104,1124],(2,_)=>&[304,305,306,303,301,1105,1125],
        (3,0)=>&[400,401,402,403,1106,1126],(3,_)=>&[404,405,406,403,400,1107,1127],
        (4,0)=>&[500,501,502,505,1108,1128],(4,_)=>&[504,506,505,502,501,1109,1129],
        (5,0)=>&[600,601,602,603,1110,1130],(5,_)=>&[604,605,606,602,601,1111,1131],
        (6,0)=>&[700,701,702,706,1112,1132],(6,_)=>&[703,704,705,706,702,1113,1133],
        (7,0)=>&[800,801,802,803,1114,1134],(7,_)=>&[804,805,806,800,807,1115,1135],
        (8,0)=>&[900,901,902,903,1116,1136],(8,_)=>&[904,905,906,902,901,1117,1137],
        (9,0)=>&[1000,1001,1002,1003,1118,1138,1140],_=>&[1005,1006,1007,1003,1000,1119,1139,1141],
    }
}
// 0 short strike/sweep, 1 directed fan/ray, 2 area confinement, 3 wave/ring,
// 4 reinforcement, 5 mobile / follow-up signature. Category differences
// prefer coherent complementary combinations rather than repeat a single shot.
fn kind110(code:i32)->i32{
    match code{
        1120..=1139=>6,1140|1141=>7,
        100|300|305|500|801|900|906|1100|1106|1114=>0,
        101|201|401|406|506|603|606|701|704|803|807|903|1001|1007|1110|1112=>1,
        104|200|204|205|302|304|306|404|405|505|600|604|601|702|705|802|805|901|905|1002|1006|1104|1108|1119=>2,
        105|203|301|400|501|504|605|700|703|806|904|1000|1005=>3,
        102|202|303|403|502|602|706|800|804|902|1003|1103|1115=>4,
        _=>5,
    }
}
fn expensive110(code:i32)->bool{
    code>=FIRST_PHRASE112||matches!(code,104|203|204|205|304|404|405|504|505|604|605|703|704|705|804|805|806|904|905|1005|1006|1103|1107|1109|1111|1113|1115|1116|1117|1118|1119)
}
fn hash_tempo110(mut n:u64)->f32{
    n^=n>>30;n=n.wrapping_mul(0xbf58476d1ce4e5b9);n^=n>>27;n=n.wrapping_mul(0x94d049bb133111eb);n^=n>>31;
    (n&65535)as f32/65535.
}
impl VaultCore{
    fn ensure_tempo110(&mut self,e:Enemy){
        if self.boss_tempo110.z!=e.z||self.boss_tempo110.phase!=e.phase{
            let old=self.boss_tempo110;
            // Phase II has a fresh attack bag; never a new damage reservoir.
            let same=old.budget_z==e.z;
            self.boss_tempo110=BossTempo110{z:e.z,phase:e.phase,
                budget:if same{old.budget}else{0.},budget_time:if same{old.budget_time}else{0.},
                budget_z:if same{old.budget_z}else{0},last_raw:if same{old.last_raw}else{0.},
                last_allowed:if same{old.last_allowed}else{0.},limited:if same{old.limited}else{0},..BossTempo110::default()};
        }
    }
    fn boss_pressure110(&self,e:Enemy)->(usize,usize,usize){
        let hs:Vec<&Hazard03>=self.hazards03.iter().filter(|h|h.owner==e.z&&h.damage>0.&&h.warning<=0.&&h.active>0.14).collect();
        let shots=self.bullets.iter().filter(|b|b.hostile&&b.life>0.&&b.p.distance_to(self.p)<165.).count();
        // Sample multiple 42-unit dodge routes around actual player position.
        // This is a conservative spacing heuristic, not a damage immunity.
        // Only active geometry is counted (not invisible future windups).
        let safe=(0..12).filter(|i|{
            let p=self.p+unit03(*i as f32*TAU03/12.)*42.;
            self.valid(p,6.)&&p.distance_to(e.p)>self.boss_contact09()+7.
              &&!hs.iter().any(|h|h.contains(p))
        }).count();
        (hs.len(),shots,safe)
    }
    fn boss_start110(&mut self,e:&mut Enemy)->bool{
        if self.music_blocks_boss113(){e.cool=0.20;return false;}
        self.ensure_tempo110(*e);
        let (hazards,shots,safe)=self.boss_pressure110(*e);
        let ph=e.phase;let hard=hazards>=if ph==0{9}else{11}||shots>=46;
        let cramped=hazards>=3&&safe<3 || shots>22&&hazards>=3;
        if hard||cramped&&self.boss_tempo110.pressure_wait<1.10{
            // No shortening a real cast and no cancellation of real hazards.
            // A brief beat lengthens if an earlier pattern still fills routes.
            e.cool=0.22;self.boss_tempo110.pressure_wait+=0.22;
            self.boss_tempo110.blocked=self.boss_tempo110.blocked.saturating_add(1);
            return false;
        }
        true
    }
    fn choose_boss_pattern110(&mut self,e:Enemy,serial:u32,dir:Vector2)->i32{
        self.ensure_tempo110(e);
        let b=self.biome03();let pool=patterns110(b,e.phase);let all=(1u16<<pool.len())-1;
        let (hs,shots,safe)=self.boss_pressure110(e);
        let dist=e.p.distance_to(self.p);let reach=self.boss_contact09();
        let zone=if dist<reach+62.{0}else if dist>reach+142.{2}else{1};
        let cramped=self.p.x<95.||self.p.x>545.||self.p.y<106.||self.p.y>285.||safe<4;
        let minions=self.enemies.iter().filter(|a|!a.boss&&a.hp>0.).count()
            +self.hazards03.iter().filter(|h|h.owner==e.z&&h.spawn_k>=0&&h.warning>0.).count();
        let st=self.boss_tempo110;
        let mut bag=if st.remaining==0{all}else{st.remaining};
        let eligible=(0..pool.len()).filter(|&i|(kind110(pool[i])!=4||pool[i]>=NEW_FIRST102||minions<4)&&self.music_eligible113(pool[i],e.phase)).fold(0u16,|mask,i|mask|(1<<i));
        // Don't stall for a summoned mob to die: keep other patterns rotating.
        if bag&eligible==0{bag=all;}
        let choices=bag&eligible;
        let mut best=0usize;let mut best_score=f32::NEG_INFINITY;
        for (i,&code) in pool.iter().enumerate(){
            if choices&(1<<i)==0{continue;}
            let cat=kind110(code);let heavy=expensive110(code);
            let noise=hash_tempo110((self.seed as u64)^((b as u64)<<48)^((e.phase as u64)<<40)^((serial as u64)<<11)^(code as u64));
            // Deliberate, shuffled bag: near targets favor sweeps; far targets
            // lanes/rays; mid-range alternate rings, fans, and mobile casts.
            let mut score=match (zone,cat){
                (0,0)=>2.7,(0,3)=>1.4,(0,5)=>1.2,(0,1)=>0.3,
                (2,1)=>2.6,(2,2)=>2.2,(2,0)=>-2.0,(2,5)=>1.5,
                (1,3)=>1.6,(1,1)=>1.4,(1,5)=>1.6,(1,4)=>0.4,_=>0.7,
            }+noise*1.6;
            if code==st.last{score-=9.;}
            if cat==st.category{score-=1.4;}
            if cat==4&&minions>1{score-=2.;}
            if hs>0&&heavy{score-=if hs>=4{3.6}else{0.8};}
            if hs>0&&!heavy&&cat!=4{score+=0.9;}
            if shots>16&&cat==3{score-=1.2;}
            if cramped&&heavy{score-=1.3;}
            // Each signature remains identifiable, first within the initial
            // three beats, then regularly as rotations refill. Its exact old
            // hazard ids and windup/geometry are preserved.
            if code>=NEW_FIRST102&&code<FIRST_PHRASE112{
                let due=if st.count==0{0.3}else if st.count==1{1.8}else if st.since_signature>=2{5.0}else{0.5};
                score+=due;
                if st.since_signature>=4{score+=5.;}
            }
            if code>=FIRST_PHRASE112&&code<=LAST_PHRASE112{
                score+=if st.count==0{1.3}else if st.since_phrase>=2{5.6}else if st.since_phrase==1{2.9}else{0.45};
                // Heavy lingering fields can delay one phrase, never omit it
                // forever: the original bag ensures the beat eventually occurs.
                if st.since_phrase>=4{score+=4.;}
            }
            if matches!(code,ENSEMBLE_I113|ENSEMBLE_II113){
                // The ensemble is a distinct card in the old shuffled bag;
                // don't starve the original signature or 0.11.2 phrase.
                score+=if st.count==0{1.4}else if st.since_music>=3{5.8}else if st.since_music>=2{3.4}else{0.7};
            }
            if score>best_score{best_score=score;best=i;}
        }
        let code=pool[best];let cat=kind110(code);
        let st=&mut self.boss_tempo110;
        st.remaining=bag&!(1<<best);st.last=code;st.category=cat;st.count=st.count.wrapping_add(1);
        st.since_signature=if code>=NEW_FIRST102&&code<FIRST_PHRASE112{0}else{st.since_signature.saturating_add(1)};st.since_phrase=if (FIRST_PHRASE112..=LAST_PHRASE112).contains(&code){0}else{st.since_phrase.saturating_add(1)};st.since_music=if matches!(code,ENSEMBLE_I113|ENSEMBLE_II113){0}else{st.since_music.saturating_add(1)};
        if hs>0{st.overlaps=st.overlaps.saturating_add(1);}
        st.pressure_wait=0.;st.mode=zone;
        let side=if dir.cross(CENTER-e.p)>=0.{1.}else{-1.};
        st.side=if st.count&1==0{side}else{-side};
        code
    }
    fn boss_recover110(&mut self,e:&mut Enemy){
        let st=&mut self.boss_tempo110;
        let code=st.last;let ph=e.phase;
        let scale=if ph==0{0.74}else{0.66};
        let minimum=if kind110(code)==4{0.92}else if expensive110(code){if ph==0{0.82}else{0.72}}else if ph==0{0.52}else{0.43};
        // Actual normal recovery remains finite and never overlaps an
        // outstanding committed lunge. 0.10.2 damage/HP untouched.
        e.cool=(e.cool*scale).max(minimum);st.recovery=e.cool;
    }
    fn boss_steer110(&self,e:Enemy,d:f32,dir:Vector2,base:(Vector2,f32))->(Vector2,f32){
        let st=self.boss_tempo110;
        if st.z!=e.z||st.phase!=e.phase||e.cool<=0.15||st.count==0{return base;}
        // Body-anchored sweeps remain organically rooted while the direct
        // collision is live. Autonomous hazards can coexist with a sidestep.
        if self.hazards03.iter().any(|h|h.owner==e.z&&h.warning<=0.&&h.active>0.16&&matches!(h.kind,45|51|54|59)&&h.p.distance_to(e.p)<30.){return (base.0,base.1*0.45);}
        let b=self.biome03();let side=perp03(dir)*st.side;
        let desired=self.boss_contact09()+if matches!(b,0|2|7|8){47.}else{79.};
        let near=if d<desired*0.85{-0.45}else if d>desired*1.20{0.9}else{0.10};
        let fresh=(e.cool/st.recovery.max(0.1)).clamp(0.,1.);
        let tactic=if matches!(b,0|2|7|8){dir*near+side*0.32}
            else if matches!(b,3|5|6|9){side*0.90+dir*near*0.52}
            else{dir*near*0.58+side*0.62};
        // Real movement through existing wall-aware centre/body constraints.
        // Light bosses evade laterally; massive bodies press in slower arcs.
        let blend=if matches!(b,1|7|8){0.42}else{0.60};
        let strength=if matches!(b,1|7|8){1.21}else{1.42};
        let v=base.0*(1.-blend)+tactic*blend;
        (v,base.1*(1.+(strength-1.)*fresh))
    }
    fn boss_throughput110(&self)->f32{14.+self.difficulty117()*2.2}
    pub(super) fn boss_budget_damage110(&mut self,e:Enemy,damage:f32)->f32{
        self.ensure_tempo110(e);
        let rush=self.rush08.active();let rate=self.boss_throughput110();let cap=rate*1.65;
        let t=self.t;let st=&mut self.boss_tempo110;
        if st.budget_z!=e.z{st.budget_z=e.z;st.budget=cap;st.budget_time=t;st.limited=0;}
        let amount=damage.max(0.);st.last_raw=amount;
        if rush{st.last_allowed=amount;return amount;}
        let elapsed=(t-st.budget_time).max(0.);st.budget=(st.budget+elapsed*rate).min(cap);st.budget_time=t;
        let full=amount.min(st.budget);st.budget=(st.budget-full).max(0.);
        let excess=amount-full;
        // Unlike a hard cap, even very strong builds retain meaningful bonus
        // damage. This compresses massive same-frame bursts, never nullifies
        // a real hit, and naturally refills when the player evades/reloads.
        if excess>0.0001{st.limited=st.limited.saturating_add(1);}
        let actual=full+excess*0.28;st.last_allowed=actual;actual
    }
    pub(super) fn boss_dps_data110_impl(&self)->PackedFloat32Array{
        let a=self.boss_tempo110;let active=self.enemies.iter().any(|e|e.boss&&e.hp>0.&&e.z==a.z);
        let rate=if self.rush08.active(){0.}else{self.boss_throughput110()};let cap=rate*1.65;
        let current=if a.budget_z==a.z{(a.budget+(self.t-a.budget_time).max(0.)*rate).min(cap)}else{cap};
        PackedFloat32Array::from(&[active as i32 as f32,rate,cap,current,a.last_raw,a.last_allowed,a.limited as f32][..])
    }
    pub(super) fn boss_tempo_data110_impl(&self)->PackedInt32Array{
        let a=self.boss_tempo110;
        let active=self.enemies.iter().any(|e|e.boss&&e.hp>0.&&e.z==a.z);
        PackedInt32Array::from(&[active as i32,a.phase,a.last,a.category,a.remaining as i32,a.count as i32,a.blocked as i32,a.mode,a.overlaps as i32][..])
    }
}
