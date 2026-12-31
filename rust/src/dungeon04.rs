use super::*;
use std::collections::VecDeque;

const D03_START: usize = 14;
const SHOP_MIN_DISTANCE119:i32=4;
fn shop_neighbor119(i:usize,d:usize)->Option<usize>{
    let x=(i%6)as i32;let y=(i/6)as i32;
    let(dx,dy)=[(0,-1),(1,0),(0,1),(-1,0)][d];let a=x+dx;let b=y+dy;
    if (0..6).contains(&a)&&(0..6).contains(&b){Some((b*6+a)as usize)}else{None}
}
// Real reciprocal visible-room edges, not Manhattan distance. Hidden pendant
// branches are absent from this graph and cannot create short routes.
fn shop_dist119(links:&[u8;36],start:usize)->[i32;36]{
    let mut dist=[-1;36];let mut q=[0usize;36];let(mut read,mut end)=(0,1);q[0]=start;dist[start]=0;
    while read<end{let i=q[read];read+=1;
        for d in 0..4{if links[i]&(1<<d)==0{continue;}
            if let Some(j)=shop_neighbor119(i,d){
                if dist[j]<0&&links[j]&(1<<((d+2)%4))!=0{
                    dist[j]=dist[i]+1;q[end]=j;end+=1;
                }
            }
        }
    }
    dist
}
fn shop_branches119(links:&[u8;36],start:usize,dist:&[i32;36])->[u8;36]{
    let mut b=[0u8;36];
    for depth in 0..36{
        for i in 0..36{if dist[i]!=depth{continue;}
            for d in 0..4{if links[i]&(1<<d)==0{continue;}
                if let Some(j)=shop_neighbor119(i,d){if dist[j]==depth+1&&links[j]&(1<<((d+2)%4))!=0{
                    b[j]|=if i==start{1<<d}else{b[i]};
                }}
            }
        }
    }
    b
}
// Candidates are shuffled by the real generation RNG beforehand. Pair scoring
// finds long walking routes, preferring separate start branches and rooms off
// the boss critical path when comparably distant. A second shop is not forced.
fn shop_pair119(links:&[u8;36],start:usize,candidates:&[usize],critical:&[usize])->Vec<usize>{
    let depths=shop_dist119(links,start);let branch=shop_branches119(links,start,&depths);
    let valid:Vec<usize>=candidates.iter().copied().filter(|&i|i<36&&i!=start&&depths[i]>=0).collect();
    let mut best:Option<(i32,usize,usize)>=None;
    for (p,&a) in valid.iter().enumerate(){
        let ds=shop_dist119(links,a);
        for &b in &valid[p+1..]{
            let d=ds[b];if a==b||d<SHOP_MIN_DISTANCE119{continue;}
            let separate=branch[a]!=0&&branch[b]!=0&&branch[a]&branch[b]==0;
            let off=(!critical.contains(&a))as i32+(!critical.contains(&b))as i32;
            // Each extra corridor outweighs side preference. A fully disjoint
            // branch may win against one extra corridor, never against two.
            let score=d*8+(separate as i32)*9+off*2;
            if best.map(|(s,_,_)|score>s).unwrap_or(true){best=Some((score,a,b));}
        }
    }
    if let Some((_,a,b))=best{
        // The general supply shop is the nearer of the two, economizing scarce
        // health and supplies even when both merchant rooms lie on side routes.
        if depths[a]>depths[b]{vec![b,a]}else{vec![a,b]}
    }else if let Some(&a)=valid.iter().min_by_key(|&&a|(depths[a],critical.contains(&a))){vec![a]}
    else{Vec::new()}
}
const OFFER_POS09:[Vector2;3]=[Vector2::new(240.,145.),Vector2::new(320.,145.),Vector2::new(400.,145.)];
const REWARD_REACH09:f32=30.;
// Separate deterministic loot stream so new combat chests do not perturb the
// campaign's graph, existing combat randomness, or special-shop generation.
fn reward_hash09(mut n:u64)->u64{
    n=n.wrapping_add(0x9E3779B97F4A7C15);n=(n^(n>>30)).wrapping_mul(0xBF58476D1CE4E5B9);
    n=(n^(n>>27)).wrapping_mul(0x94D049BB133111EB);n^(n>>31)
}
#[derive(Clone,Copy)]
struct ShopItem09{kind:i32,weapon:i32,rank:i32,price:i32}
const D03_DOOR: [Vector2; 4] = [
    Vector2::new(320.,72.), Vector2::new(595.,188.),
    Vector2::new(320.,311.), Vector2::new(45.,188.),
];
const D03_ARRIVAL: [Vector2; 4] = [
    Vector2::new(320.,297.), Vector2::new(59.,188.),
    Vector2::new(320.,84.), Vector2::new(581.,188.),
];
const D03_AXIS: [Vector2; 4] = [
    Vector2::new(0.,-1.),Vector2::new(1.,0.),
    Vector2::new(0.,1.),Vector2::new(-1.,0.),
];

impl VaultCore {
    fn blank03(&mut self, kind:i32, depth:i32, links:u8)->Room {
        let combat = kind==1 || kind==4;
        let shape=if kind==1 {
            let biome=self.order[self.floor as usize];
            if biome>=4 && self.rng.range(4)!=0 {12+(biome.clamp(4,9)-4)*3+self.rng.range(3) as i32}
            else {1+self.rng.range(11) as i32}
        }else{0};
        let shape=self.apply_room_layout110(kind,shape,depth);
        Room{
            kind, links, depth,
            shape,
            cleared:!combat, visited:false, loot:false, hidden:false,
            offers:[-1;3], offer_rarity:[0;3], bought:0,
        }
    }

    fn direction03(from:usize,to:usize)->Option<usize>{
        (0..4).find(|&d| Self::neighbor(from,d)==Some(to))
    }

    fn connect03(&mut self,from:usize,to:usize)->bool {
        if let Some(d)=Self::direction03(from,to){
            if self.rooms[from].is_some() && self.rooms[to].is_some() {
                self.rooms[from].as_mut().unwrap().links |= 1<<d;
                self.rooms[to].as_mut().unwrap().links |= 1<<((d+2)%4);
                return true;
            }
        }
        false
    }

    // Random backtracking guarantees a contiguous, winding long route instead
    // of depending on unbounded random retries when the dungeon is crowded.
    fn trail03(&mut self, trail:&mut Vec<usize>, want:usize)->bool{
        if trail.len()>=want{return true;}
        let from=*trail.last().unwrap();
        let mut dirs=[0usize,1,2,3];
        for i in (1..4).rev(){let j=self.rng.range(i+1);dirs.swap(i,j);}
        for d in dirs{
            if let Some(to)=Self::neighbor(from,d){
                if trail.contains(&to){continue;}
                trail.push(to);
                if self.trail03(trail,want){return true;}
                trail.pop();
            }
        }
        false
    }

    // Graph distances are actual, not creation order. The secret doors do not
    // take part in BFS until discovered; each is a pendant leaf, so revealing
    // them never shortcuts the route to a guardian.
    fn distances03(&self)->[i32;36]{
        let mut depth=[-1i32;36];
        if self.rooms[D03_START].is_none(){return depth;}
        let mut q=VecDeque::new();q.push_back(D03_START);depth[D03_START]=0;
        while let Some(from)=q.pop_front(){
            if let Some(r)=self.rooms[from]{
                for d in 0..4{
                    if r.links&(1<<d)==0{continue;}
                    if let Some(to)=Self::neighbor(from,d){
                        if depth[to]>=0{continue;}
                        if let Some(t)=self.rooms[to]{
                            if !t.hidden && t.links&(1<<((d+2)%4))!=0{
                                depth[to]=depth[from]+1;q.push_back(to);
                            }
                        }
                    }
                }
            }
        }
        depth
    }

    // Difficulty grows along the generated graph, never with room visits.
    // The boss is the farthest visible room; stored BFS depth remains stable
    // when secret pendant branches are discovered. No combat RNG is needed.
    fn ordinary_tier1210(&self,r:Room)->i32{
        let boss_depth=self.rooms.iter().flatten().find(|q|q.kind==4)
            .map(|q|q.depth).unwrap_or(8).max(1);
        if r.depth<=2||r.depth*4<=boss_depth{0}
        else if r.depth*4>=boss_depth*3&&r.depth>=5{2}
        else{1}
    }
    fn ordinary_roll1210(&self,salt:u64)->u64{
        reward_hash09(self.seed as u64
            ^(self.floor as u64+1).wrapping_mul(0xD6E8FEB86659FD93)
            ^(self.room as u64+1).wrapping_mul(0x9E3779B97F4A7C15)^salt)
    }
    pub(super) fn ordinary_waves1210(&self,r:Room)->i32{
        let roll=self.ordinary_roll1210(0x6C932C81A0B4DA2F)%100;
        let profile=crate::risk110::profile110(r.shape);
        match self.ordinary_tier1210(r){
            0=>1,
            1=>{
                let boss_depth=self.rooms.iter().flatten().find(|q|q.kind==4)
                    .map(|q|q.depth).unwrap_or(8).max(1);
                // Reinforcement halls retain more two-wave encounters, but
                // no early layout can unexpectedly force three waves.
                let chance=if r.depth*2>=boss_depth{65}else{35};
                1+(roll<(chance+if profile==2{10}else{0}))as i32
            },
            _=>2+(roll<if profile==2{20}else{10})as i32,
        }
    }
    pub(super) fn ordinary_mobs1210(&self,r:Room)->usize{
        let tier=self.ordinary_tier1210(r) as usize;
        let floor_bonus=(self.floor.clamp(0,5)/2)as usize;
        let profile=crate::risk110::profile110(r.shape);
        let roll=self.ordinary_roll1210(0x84E95B31F3A14767)%100;
        let varied=(roll<if profile==3{65}else{50}) as usize;
        // A later wave has up to one more enemy; eight is a hard cap.
        // Floor-to-floor growth is modest and no health/damage is raised.
        (3+tier+floor_bonus+varied+(self.wave>=2)as usize).min(8)
    }

    fn rarity_roll03(&mut self,bonus:i32)->i32{
        // Luck rises each floor, but the highest grade stays uncommon.
        let roll=self.rng.range(100) as i32+(5*self.floor).min(28)+bonus;
        if roll>=106{3}else if roll>=85{2}else if roll>=57{1}else{0}
    }

    fn make_offers03(&mut self,kind:i32)->([i32;3],[i32;3]){
        let mut ids=[-1;3];let mut rares=[0;3];
        let biome=self.order[self.floor as usize];let cosmic=biome>=4;
        let theme=(biome+6).clamp(10,15);
        let count=if cosmic||self.floor>=4{16}else{10};
        match kind {
            0=>{
                ids[0]=if cosmic{if self.rng.range(3)==0{theme}else{6+self.rng.range(10) as i32}}else{6+self.rng.range(4) as i32};
                rares[0]=self.rarity_roll03(0);
                if cosmic {rares[0]=rares[0].max(if self.difficulty117()>=7.{2}else{1});}
            }
            3=>{
                ids[2]=if cosmic&&self.rng.range(4)==0{theme}else{self.pick_weapon110(count as i32)};
                rares[2]=self.rarity_roll03(16).max(1);
            }
            5=>{
                if cosmic {
                    // Local relic weapon always available; the other two slots
                    // contain genuinely distinct alternatives across the arsenal.
                    ids[0]=theme;rares[0]=self.rarity_roll03(20).max(if self.difficulty117()>=7.{2}else{1});
                    let mut pool:Vec<i32>=self.weapon_pool110(count as i32).into_iter().filter(|x|*x!=theme&&!self.weapon.contains(x)).collect();
                    for i in 1..3{
                        let total=crate::weapon129::weight_sum129(&pool);let n=crate::weapon129::weighted_index129(&pool,self.rng.range(total)as u64);ids[i]=pool.swap_remove(n);
                        rares[i]=self.rarity_roll03(8+i as i32*8).max(1);
                    }
                    // Vary the pedestal that holds the local item. No fixed
                    // key always grants the newest weapon.
                    let pos=self.rng.range(3);ids.swap(0,pos);rares.swap(0,pos);
                }else{
                    let mut pool:Vec<i32>=self.weapon_pool110(count as i32).into_iter().filter(|x|!self.weapon.contains(x)).collect();
                    for i in 0..3{let total=crate::weapon129::weight_sum129(&pool);let n=crate::weapon129::weighted_index129(&pool,self.rng.range(total)as u64);ids[i]=pool.swap_remove(n);rares[i]=self.rarity_roll03(8+i as i32*8);}
                    rares[1]=rares[1].max(1);
                }
            }
            6|7=>{
                ids[1]=if cosmic&&self.rng.range(2)==0{theme}else{self.pick_weapon110(count as i32)};
                rares[1]=self.rarity_roll03(33).max(if kind==7{2}else{1});
            }
            _=>{}
        }
        for i in 0..3{if ids[i]>=0{rares[i]=crate::weapon129::actual_grade129(ids[i],rares[i]);}}
        (ids,rares)
    }

    fn assign_special03(&mut self, at:usize, kind:i32){
        let (offers,offer_rarity)=self.make_offers03(kind);
        if let Some(r)=self.rooms[at].as_mut(){
            r.kind=kind;r.shape=if kind==4&&self.order[self.floor as usize]>=4{30+(self.order[self.floor as usize]-4)}else{0};r.cleared=kind!=1&&kind!=4;r.loot=false;
            r.offers=offers;r.offer_rarity=offer_rarity;r.bought=0;
        }
    }

    pub(super) fn generate03(&mut self){
        self.ground_weapons124.clear();self.ground_token124=0;
        // Independent, deterministic floor layout stream. Earlier combat RNG
        // cannot change later room generation for the same explicit seed.
        self.rng=Rng(crate::campaign010::campaign_floor_seed010(self.seed,self.floor,self.order[self.floor as usize]));
        self.world_floor_reset110();self.rooms=[None;36];self.room=D03_START;
        self.guard114=0.;self.cancel_impulse115();self.walk114=Vector2::ZERO;self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;self.dungeon_event=0;
        self.crate_broken=[0;36];
        let start=self.blank03(0,0,0);self.rooms[D03_START]=Some(start);

        // 18--23 connected visible rooms plus 2--3 optional secret branches.
        // This is a true dungeon graph on the original six-by-six map, not a
        // linear chain with cosmetics pasted onto its dead ends.
        let visible_goal=18+self.rng.range(6);
        let mut trail=vec![D03_START];let trail_len=8+self.rng.range(2);
        let _=self.trail03(&mut trail,trail_len);
        for k in 1..trail.len(){
            let at=trail[k];let rr=self.blank03(1,k as i32,0);self.rooms[at]=Some(rr);
            self.connect03(trail[k-1],at);
        }
        let terminal=*trail.last().unwrap();
        let mut visible=trail.clone();
        while visible.len()<visible_goal{
            let mut candidates=Vec::new();
            for &from in &visible{
                if from==terminal{continue;}
                let r=self.rooms[from].unwrap();
                for d in 0..4 {
                    if let Some(to)=Self::neighbor(from,d){
                        if self.rooms[to].is_none(){candidates.push((from,to,r.depth+1));}
                    }
                }
            }
            if candidates.is_empty(){
                // In the rare dense graph, the backbone terminal can branch.
                for d in 0..4{if let Some(to)=Self::neighbor(terminal,d){if self.rooms[to].is_none(){candidates.push((terminal,to,self.rooms[terminal].unwrap().depth+1));}}}
            }
            if candidates.is_empty(){break;}
            // Early branches leave real choices near start; later growth tends
            // to extend longer side routes. The graph remains fully connected.
            let (from,to,depth)=candidates[self.rng.range(candidates.len())];
            let rr=self.blank03(1,depth,0);self.rooms[to]=Some(rr);self.connect03(from,to);visible.push(to);
        }
        let deps=self.distances03();
        // Preserve the longest actual shortest route while adding occasional
        // loops between same-depth or adjacent-depth branches.
        let mut boss=*visible.iter().filter(|&&i|i!=D03_START).max_by_key(|&&i|(deps[i],self.rooms[i].unwrap().links.count_ones()==1)).unwrap();
        let mut loops=Vec::new();
        for &a in &visible{
            if a==boss{continue;}
            for d in [1usize,2usize]{
                if let Some(b)=Self::neighbor(a,d){
                    if b==boss||!visible.contains(&b){continue;}
                    let r=self.rooms[a].unwrap();
                    if r.links&(1<<d)==0 && (deps[a]-deps[b]).abs()<=1 {loops.push((a,b));}
                }
            }
        }
        let loop_goal=1+self.rng.range(3);
        for _ in 0..loop_goal {if loops.is_empty(){break;}let k=self.rng.range(loops.len());let(a,b)=loops.swap_remove(k);self.connect03(a,b);}
        let deps=self.distances03();
        boss=*visible.iter().filter(|&&i|i!=D03_START).max_by_key(|&&i|(deps[i],self.rooms[i].unwrap().links.count_ones()==1)).unwrap();
        for &i in &visible{self.rooms[i].as_mut().unwrap().depth=deps[i];}
        self.assign_special03(boss,4);

        // Identify one shortest path and keep most of its rooms combat rooms.
        let mut critical=vec![boss];let mut cur=boss;
        while deps[cur]>0 {
            let prev=(0..4).filter(|d|self.rooms[cur].unwrap().links&(1<<d)!=0).filter_map(|d|Self::neighbor(cur,d)).find(|&j|deps[j]==deps[cur]-1);
            if let Some(j)=prev{critical.push(j);cur=j;}else{break;}
        }
        self.assign_risk_rooms110(&visible,&critical,boss);
        self.assign_world_rooms110(&visible,&critical,boss);
        let mut side:Vec<usize>=visible.iter().copied().filter(|i|*i!=D03_START&&*i!=boss&&!critical.contains(i)&&self.rooms[*i].unwrap().kind==1).collect();
        let mut main:Vec<usize>=visible.iter().copied().filter(|i|*i!=D03_START&&*i!=boss&&critical.contains(i)&&self.rooms[*i].unwrap().kind==1).collect();
        for i in(1..side.len()).rev(){let j=self.rng.range(i+1);side.swap(i,j);}
        for i in(1..main.len()).rev(){let j=self.rng.range(i+1);main.swap(i,j);}
        main.extend(side);
        // A shop is any of kinds 3, 5 or 7. Risk trial and shrine
        // interactions are not merchants: they carry no shop stock.
        let mut links=[0u8;36];
        for &i in &visible{links[i]=self.rooms[i].unwrap().links;}
        let shops=shop_pair119(&links,D03_START,&main,&critical);
        if let Some(&i)=shops.first(){self.assign_special03(i,3);}
        if let Some(&i)=shops.get(1){
            let kind=if self.rng.range(2)==0{5}else{7};
            self.assign_special03(i,kind);
        }
        main.retain(|i|!shops.contains(i));
        // Preserve the original count of reward chests; surplus shop slots
        // remain ordinary fights rather than handing out extra free rewards.
        let treasure_count=if visible_goal>=21{2}else{1};
        for _ in 0..treasure_count{if let Some(i)=main.pop(){self.assign_special03(i,2);}}
        self.assign_special03(D03_START,0);

        let secret_goal=2+self.rng.range(2);
        for _ in 0..secret_goal{
            let mut hidden_edges=Vec::new();
            for &from in &visible{
                // Only attach a secret where its depth cannot exceed boss depth.
                // A sealed optional corridor never becomes the critical route.
                if from==boss || deps[from]+1>deps[boss]{continue;}
                for d in 0..4{
                    if let Some(to)=Self::neighbor(from,d){
                        if self.rooms[to].is_none(){hidden_edges.push((from,to,d));}
                    }
                }
            }
            if hidden_edges.is_empty(){break;}
            let (from,to,d)=hidden_edges[self.rng.range(hidden_edges.len())];
            let mut r=self.blank03(6,deps[from]+1,1<<((d+2)%4));r.hidden=true;
            let (offers,rarity)=self.make_offers03(6);r.offers=offers;r.offer_rarity=rarity;
            // Keep the source link latent. The reciprocal is added only when
            // the player explores a suspicious seam with the interact key.
            self.rooms[to]=Some(r);
        }
        // Do not give the starting hero a free weapon/HP/relic selection.
        // The former starter roll was still consumed above to keep generation
        // random-stream compatibility. Its items are now physically absent.
        if let Some(r)=self.rooms[D03_START].as_mut(){r.offers=[-1;3];r.offer_rarity=[0;3];r.bought=7;r.loot=true;}
        self.world_secret_source110();
        self.assign_combat_chests09();
        self.enter03(D03_START,None);
    }

    fn assign_combat_chests09(&mut self){
        let salt=(self.seed as u64)^((self.floor as u64+1).wrapping_mul(0xD6E8FEB86659FD93));
        let mut candidates=Vec::new();let mut chosen=Vec::new();
        for (i,r) in self.rooms.iter().enumerate(){
            if r.map(|q|q.kind==1&&!q.hidden).unwrap_or(false){
                let hash=reward_hash09(salt^(i as u64).wrapping_mul(0x9E3779B97F4A7C15));
                candidates.push((i,hash));if hash%100<25{chosen.push((i,hash));}
            }
        }
        if chosen.is_empty(){if let Some(&v)=candidates.iter().min_by_key(|(_,h)|*h){chosen.push(v);}}
        let count=if self.floor>=4||self.order[self.floor as usize]>=4{16}else{10};
        for (i,h) in chosen{
            let item_hash=reward_hash09(h^0x7C44E5128DA6F2B1);
            let ids:Vec<i32>=self.weapon_pool110(count).into_iter().filter(|id|!self.weapon.contains(id)).collect();
            if ids.is_empty(){continue;}
            let id=ids[crate::weapon129::weighted_index129(&ids,item_hash)];
            let roll=(reward_hash09(item_hash)%100) as i32+(5*self.floor).min(28);
            let rank=if roll>=106{3}else if roll>=85{2}else if roll>=57{1}else{0};
            if let Some(r)=self.rooms[i].as_mut(){r.offers[0]=id;r.offer_rarity[0]=crate::weapon129::actual_grade129(id,rank);}
        }
    }
    pub(super) fn campaign_chest_data09(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room] else{return PackedFloat32Array::new();};
        if r.kind!=1||r.offers[0]<0{return PackedFloat32Array::new();}
        let status=if r.loot{1.}else if !self.unlocked||!r.cleared{2.}else{0.};
        let at=self.world_chest_position1210();
        PackedFloat32Array::from(&[at.x,at.y,r.offers[0] as f32,r.offer_rarity[0] as f32,status][..])
    }
    fn combat_chest_interact09(&mut self,choice:i32){
        let at=self.world_chest_position1210();
        if choice!=0||self.p.distance_to(at)>REWARD_REACH09{return;}
        let mut r=self.rooms[self.room].unwrap();
        if r.kind!=1||!r.cleared||!self.unlocked||r.offers[0]<0||r.loot{return;}
        if !self.world_chest_gate110(r){return;}
        if !self.equip_reward_at124(r.offers[0],r.offer_rarity[0],at,true){return;}
        r.loot=true;r.bought=1;self.rooms[self.room]=Some(r);
    }
    fn treasure_kind09(&self)->i32{
        let h=reward_hash09((self.seed as u64)^((self.floor as u64+1).wrapping_mul(0x9E3779B9))^((self.room as u64+1).wrapping_mul(0xC2B2AE3D)));
        if h%5<2 && (0..18).any(|id|self.relic_allowed110(id)&&self.relic&(1u32<<id)==0){2}else if h%5==2{1}else{0}
    }
    pub(super) fn campaign_reward_data09(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room] else{return PackedFloat32Array::new();};
        if r.kind!=2{return PackedFloat32Array::new();}
        let kind=self.treasure_kind09();let amount=match kind{0=>7+self.floor.min(3)*2,1=>2,_=>1};
        let at=self.world_chest_position1210();
        PackedFloat32Array::from(&[at.x,at.y,kind as f32,amount as f32,if kind==1{30.}else{0.},if r.loot{1.}else{0.}][..])
    }
    fn reward_chest_interact09(&mut self,choice:i32){
        let at=self.world_chest_position1210();
        if choice!=0||self.p.distance_to(at)>REWARD_REACH09{return;}
        let mut r=self.rooms[self.room].unwrap();if r.kind!=2||r.loot||!self.unlocked{return;}
        if !self.world_chest_gate110(r){return;}
        match self.treasure_kind09(){
            0=>{self.coins+=7+self.floor.min(3)*2;self.dungeon_event=4;},
            1=>{self.hp=(self.hp+2.).min(self.max_hp);self.armor=3.;self.energy=(self.energy+30.).min(100.);self.dungeon_event=3;},
            _=>{if self.grant_relic03()<0{self.coins+=6;self.dungeon_event=4;}else{self.dungeon_event=2;}},
        }
        r.loot=true;r.bought=7;self.rooms[self.room]=Some(r);
    }
    fn weapon_item09(weapon:i32,rank:i32)->ShopItem09{
        let rank=crate::weapon129::actual_grade129(weapon,rank);ShopItem09{kind:0,weapon,rank,price:6+3*rank}
    }
    fn shop_items09(r:Room)->Option<[ShopItem09;3]>{
        let heal=ShopItem09{kind:1,weapon:-1,rank:-1,price:6};
        let energy=ShopItem09{kind:2,weapon:-1,rank:-1,price:3};
        let relic=ShopItem09{kind:3,weapon:-1,rank:-1,price:9};
        let ammo=ShopItem09{kind:4,weapon:-1,rank:-1,price:4};
        // Actual finite stock, still exactly three physical merchandise items.
        let supply=match (r.depth+r.offers[2].max(0))%3{1=>ammo,_=>energy};
        match r.kind{
            3=>Some([heal,supply,Self::weapon_item09(r.offers[2],r.offer_rarity[2])]),
            5=>Some(std::array::from_fn(|i|Self::weapon_item09(r.offers[i],r.offer_rarity[i]))),
            7=>Some([relic,Self::weapon_item09(r.offers[1],r.offer_rarity[1]),if r.depth%2==0{heal}else{ammo}]),
            _=>None,
        }
    }
    pub(super) fn campaign_shop_data09(&self)->PackedFloat32Array{
        if self.rush08.active()||self.corridor_dir>=0||self.dead||self.win{return PackedFloat32Array::new();}
        let Some(r)=self.rooms[self.room] else{return PackedFloat32Array::new();};
        let Some(items)=Self::shop_items09(r) else{return PackedFloat32Array::new();};
        let mut data=[0.;21];
        for i in 0..3{let j=i*7;let w=items[i];let p=OFFER_POS09[i];
            data[j]=p.x;data[j+1]=p.y;data[j+2]=w.kind as f32;data[j+3]=w.weapon as f32;data[j+4]=w.rank as f32;data[j+5]=w.price as f32;data[j+6]=if r.bought&(1<<i)!=0{1.}else{0.};
        }
        PackedFloat32Array::from(&data[..])
    }
    fn shop_interact09(&mut self,choice:i32){
        if !(0..3).contains(&choice){return;}
        let i=choice as usize;let bit=1u8<<i;
        if self.p.distance_to(OFFER_POS09[i])>REWARD_REACH09{return;}
        let mut r=self.rooms[self.room].unwrap();
        let Some(items)=Self::shop_items09(r) else{return;};let item=items[i];
        if r.bought&bit!=0{self.dungeon_event=7;return;}
        if item.kind==0&&!self.can_equip_reward124(item.weapon,item.rank){self.dungeon_event=47;return;}
        if item.kind==4&&!self.can_ammo110(){self.dungeon_event=7;return;}
        if item.kind==5&&!self.can_buy_key110(){self.dungeon_event=7;return;}
        if self.coins<item.price{self.dungeon_event=6;return;}
        // Avoid charging for an impossible (all relics collected) reward.
        if item.kind==3&&self.grant_relic03()<0{self.dungeon_event=7;return;}
        self.coins-=item.price;
        match item.kind{
            0=>{if !self.equip_reward_at124(item.weapon,item.rank,OFFER_POS09[i],false){self.coins+=item.price;return;}},
            1=>{self.hp=(self.hp+3.).min(self.max_hp);self.armor=3.;self.dungeon_event=3;},
            2=>{self.energy=(self.energy+50.).min(100.);self.dungeon_event=8;},
            3=>{self.dungeon_event=2;},
            4=>{if self.restore_ammo110(3){self.dungeon_event=9;}},
            5=>{if self.grant_key110(){self.dungeon_event=40;}else{self.coins+=item.price;self.dungeon_event=7;return;}},
            _=>{},
        }
        r.bought|=bit;r.loot=r.bought==7;self.rooms[self.room]=Some(r);
    }

    // Irregular, traversable corridor-to-corridor rooms. The original bounds,
    // doors and art renderer stay aligned; all four entry approaches and the
    // central interaction point are clear, and each wall leaves two routes.
    pub(super) fn obstacles03(shape:i32)->Vec<(f32,f32,f32,f32)>{
        match shape{
            0=>vec![(178.,113.,23.,26.),(437.,113.,24.,26.),(178.,246.,23.,25.),(437.,246.,24.,25.)],
            1=>vec![(152.,99.,108.,35.),(380.,242.,108.,35.),(388.,111.,49.,28.),(190.,220.,46.,26.)],
            2=>vec![(87.,89.,112.,53.),(441.,89.,112.,53.),(87.,232.,112.,53.),(441.,232.,112.,53.)],
            3=>vec![(157.,163.,79.,27.),(404.,163.,79.,27.),(157.,207.,46.,23.),(437.,119.,46.,24.)],
            4=>vec![(164.,103.,35.,54.),(438.,103.,35.,54.),(281.,239.,77.,27.),(282.,91.,76.,27.)],
            5=>vec![(240.,89.,28.,62.),(373.,89.,28.,62.),(240.,231.,28.,62.),(373.,231.,28.,62.)],
            6=>vec![(113.,133.,36.,109.),(490.,133.,36.,109.),(215.,98.,49.,29.),(376.,241.,49.,29.)],
            7=>vec![(147.,104.,74.,32.),(221.,104.,27.,55.),(392.,218.,27.,55.),(419.,241.,74.,32.)],
            8=>vec![(112.,106.,25.,43.),(210.,106.,25.,43.),(402.,106.,25.,43.),(501.,106.,25.,43.),(111.,244.,25.,43.),(210.,244.,25.,43.),(402.,244.,25.,43.),(501.,244.,25.,43.)],
            9=>vec![(140.,144.,101.,30.),(399.,204.,101.,30.),(242.,89.,38.,32.),(360.,251.,38.,32.)],
            10=>vec![(199.,90.,32.,60.),(409.,90.,32.,60.),(199.,226.,32.,60.),(409.,226.,32.,60.),(265.,181.,24.,15.),(351.,181.,24.,15.)],
            11=>vec![(100.,102.,118.,25.),(422.,102.,118.,25.),(100.,252.,118.,25.),(422.,252.,118.,25.),(254.,128.,28.,25.),(357.,224.,28.,25.)],
            // World 4. A constellation of narrow, widely spaced orbital piers.
            12=>vec![(150.,100.,25.,30.),(218.,145.,27.,28.),(137.,235.,27.,30.),(463.,100.,25.,30.),(392.,145.,27.,28.),(475.,235.,27.,30.),(254.,260.,21.,20.),(366.,260.,21.,20.)],
            13=>vec![(99.,106.,98.,28.),(214.,109.,24.,51.),(442.,246.,98.,28.),(402.,193.,24.,55.),(256.,251.,32.,32.),(352.,94.,32.,32.)],
            14=>vec![(130.,141.,32.,32.),(202.,95.,32.,32.),(202.,225.,32.,32.),(408.,225.,32.,32.),(408.,95.,32.,32.),(478.,141.,32.,32.),(263.,256.,28.,24.),(351.,256.,28.,24.)],
            // World 5. Alternating high vaults create readable crescent passages.
            15=>vec![(135.,95.,101.,28.),(135.,124.,27.,55.),(404.,253.,101.,28.),(478.,198.,27.,54.),(232.,222.,34.,32.),(372.,123.,34.,32.)],
            16=>vec![(94.,112.,35.,54.),(151.,194.,36.,49.),(215.,112.,34.,54.),(491.,112.,35.,54.),(434.,194.,36.,49.),(370.,112.,34.,54.)],
            17=>vec![(149.,121.,90.,25.),(149.,231.,90.,25.),(401.,121.,90.,25.),(401.,231.,90.,25.),(274.,141.,21.,23.),(345.,215.,21.,23.)],
            // World 6. Crystalline buttresses step inward without closing a route.
            18=>vec![(94.,108.,32.,32.),(135.,140.,36.,34.),(176.,175.,38.,36.),(1.+500.,232.,32.,32.),(462.,200.,36.,32.),(419.,164.,38.,36.)],
            19=>vec![(107.,207.,78.,30.),(206.,116.,78.,30.),(356.,230.,78.,30.),(455.,136.,78.,30.),(176.,254.,28.,28.),(436.,86.,28.,28.)],
            20=>vec![(148.,95.,29.,72.),(148.,223.,29.,64.),(461.,95.,29.,71.),(461.,223.,29.,64.),(237.,134.,31.,26.),(372.,217.,31.,26.)],
            // World 7. Broken gate courts and flankable long sculptures.
            21=>vec![(96.,102.,124.,25.),(96.,251.,124.,25.),(420.,102.,124.,25.),(420.,251.,124.,25.),(226.,162.,38.,52.),(376.,162.,38.,52.)],
            22=>vec![(172.,92.,81.,28.),(172.,120.,25.,49.),(387.,246.,81.,28.),(443.,197.,25.,49.),(107.,221.,43.,32.),(490.,118.,43.,32.)],
            23=>vec![(96.,145.,28.,28.),(166.,114.,42.,42.),(166.,221.,42.,42.),(256.,97.,30.,30.),(354.,249.,30.,30.),(432.,114.,42.,42.),(432.,221.,42.,42.),(516.,145.,28.,28.)],
            // World 8. Broken mirrored slabs alternate with open firing lanes.
            24=>vec![(129.,117.,122.,33.),(389.,224.,122.,33.),(221.,237.,31.,29.),(388.,100.,31.,29.),(113.,210.,31.,29.),(496.,153.,31.,29.)],
            25=>vec![(114.,97.,34.,55.),(190.,139.,34.,55.),(236.,229.,34.,55.),(492.,229.,34.,55.),(416.,187.,34.,55.),(370.,97.,34.,55.)],
            26=>vec![(97.,103.,70.,24.),(192.,132.,81.,25.),(97.,241.,70.,24.),(192.,217.,81.,25.),(367.,132.,81.,25.),(473.,103.,70.,24.),(367.,217.,81.,25.),(473.,241.,70.,24.)],
            // World 9. Asymmetrical chaotic relics with fair wide dodge routes.
            27=>vec![(114.,89.,92.,27.),(143.,134.,36.,36.),(206.,225.,48.,29.),(431.,99.,47.,31.),(487.,204.,38.,42.),(435.,256.,91.,25.)],
            28=>vec![(151.,99.,25.,64.),(151.,234.,25.,40.),(221.,185.,28.,28.),(392.,124.,29.,29.),(465.,102.,25.,60.),(465.,224.,25.,54.),(250.,254.,32.,28.)],
            29=>vec![(117.,110.,71.,23.),(111.,237.,76.,31.),(226.,105.,31.,38.),(212.,205.,50.,25.),(398.,124.,50.,25.),(383.,235.,31.,38.),(462.,102.,76.,31.),(471.,249.,72.,23.)],
            // Guardians' ritual courts retain an uninterrupted huge arena,
            // several valid radius-22 spawn anchors and broad orbit routes.
            30=>vec![(128.,99.,24.,30.),(488.,99.,24.,30.),(128.,252.,24.,30.),(488.,252.,24.,30.)],
            31=>vec![(103.,99.,60.,24.),(477.,99.,60.,24.),(103.,259.,60.,24.),(477.,259.,60.,24.)],
            32=>vec![(151.,94.,30.,50.),(459.,94.,30.,50.),(151.,238.,30.,50.),(459.,238.,30.,50.)],
            33=>vec![(105.,108.,31.,31.),(504.,108.,31.,31.),(105.,246.,31.,31.),(504.,246.,31.,31.),(205.,92.,26.,24.),(409.,262.,26.,24.)],
            34=>vec![(133.,111.,59.,24.),(448.,111.,59.,24.),(133.,241.,59.,24.),(448.,241.,59.,24.)],
            35=>vec![(94.,95.,26.,25.),(520.,95.,26.,25.),(94.,263.,26.,25.),(520.,263.,26.,25.)],
            36..=68=>crate::risk110::layout110(shape),
            _=>vec![],
        }
    }

    pub(super) fn valid03(&self,p:Vector2,r:f32)->bool{
        if !p.x.is_finite()||!p.y.is_finite(){return false;}
        if p.x<38.+r||p.x>602.-r||p.y<65.+r||p.y>318.-r{return false;}
        let shape=if let Some(room)=self.rooms[self.room]{room.shape}else{0};
        !Self::obstacles03(shape).iter().any(|&(x,y,w,h)|p.x>x-r&&p.x<x+w+r&&p.y>y-r&&p.y<y+h+r)&&self.destructible_cover_valid110(p,r)
    }

    pub(super) fn move_at03(&self,p:Vector2,v:Vector2,r:f32)->Vector2{
        if !v.x.is_finite() || !v.y.is_finite(){return p;}
        // Prevent fast dash tunnelling through slender pillars. Separating the
        // two axes allows the player to slide naturally along the obstacle.
        let n=(v.x.abs().max(v.y.abs())/(r*0.65).max(2.)).ceil().max(1.).min(128.) as usize;
        let part=v/n as f32;let mut q=p;
        for _ in 0..n{
            let px=q+Vector2::new(part.x,0.);if self.valid03(px,r){q=px;}
            let py=q+Vector2::new(0.,part.y);if self.valid03(py,r){q=py;}
        }
        q
    }

    pub(super) fn enter03(&mut self,r:usize,d:Option<usize>){
        if r>=36||!self.rush_enter_allowed09(r){return;}
        if self.rooms[r].map(|r|r.hidden).unwrap_or(true){return;}
        self.clear_corridor_preview119();
        self.cancel_melee128(true);self.pickup_events129.clear();self.enemy_deaths1211.clear();
        self.cancel_ultimate07();self.clear_hit_push103();self.build110.room();self.flash=0.;self.risk_reset110();self.reset_room_tactics112();self.room=r;self.bullets.clear();self.enemies.clear();self.drops.clear();self.begin_resource_room110();
        self.guard114=0.;self.cancel_impulse115();self.walk114=Vector2::ZERO;self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;
        let room=self.rooms[r].as_mut().unwrap();room.visited=true;let room=*room;
        self.p=d.map(|i|D03_ARRIVAL[i.min(3)]).unwrap_or(CENTER);
        self.unlocked=room.cleared;self.wave=if room.cleared{0}else{1};
        self.waves=if room.cleared{0}else if room.kind==4{1}else if self.floor<4{1+(self.rng.range(if self.floor>=2{3}else{2}) as i32)}
            else{1+self.rng.range(2) as i32+if room.depth>=8 && self.rng.range(9)==0{1}else{0}};
        self.waves=self.risk_waves110(room,self.waves);
        self.populate_crates03();
        self.setup_traps03();
        if !self.unlocked{self.spawn_wave();}
        self.rush_entered09(r);self.tutorial_enter1214();
    }

    fn corridor_pos03(&self)->Vector2{
        let d=self.corridor_dir.clamp(0,3) as usize;
        let p=self.corridor_progress.clamp(0.,1.);
        let center=match d{
            0=>Vector2::new(320.,276.-176.*p),
            1=>Vector2::new(228.+184.*p,188.),
            2=>Vector2::new(320.,100.+176.*p),
            _=>Vector2::new(412.-184.*p,188.),
        };
        let axis=D03_AXIS[d];
        center+Vector2::new(-axis.y,axis.x)*self.corridor_lateral
    }

    // Called at the beginning of a corridor tick (before normal motion), or
    // after ordinary room movement when there is no active corridor.
    // True means the caller ends this gameplay tick: no enemies, bullets or
    // traps run in the traversable safe connecting passage.
    pub(super) fn transition03(&mut self,mv:Vector2,d:f32)->bool{
        if self.dead||self.win{return false;}
        let dt=d.clamp(0.,0.035);
        if self.corridor_dir>=0{
            let dir=self.corridor_dir as usize;
            let axis=D03_AXIS[dir];let perp=Vector2::new(-axis.y,axis.x);
            let forward=mv.dot(axis).clamp(-1.,1.);
            let sideways=mv.dot(perp).clamp(-1.,1.);
            self.corridor_lateral=(self.corridor_lateral+sideways*90.*dt).clamp(-17.,17.);
            // Short, reversible bridge between two adjacent rooms.
            
            // Match screen-axis travel: ~400 logical px vertical and ~713 horizontal.
            // Longer real passage gives the per-render camera gentle acceleration.
            let duration=if dir%2==0{1.10}else{1.45};
            self.corridor_progress+=forward*dt/duration;
            if self.corridor_progress>=1.{
                let target=self.corridor_to;self.enter03(target,Some(dir));
            }else if self.corridor_progress<=0.&&forward<0. {
                // Step out on the original side; never re-enter or respawn the
                // previous room just because the user changes their mind.
                self.p=D03_ARRIVAL[(dir+2)%4];
                self.clear_corridor_preview119();
                self.guard114=0.;self.cancel_impulse115();self.walk114=Vector2::ZERO;self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;
            }else{
                self.corridor_progress=self.corridor_progress.clamp(0.,1.);
                self.p=self.corridor_pos03();
            }
            return true;
        }
        if !self.unlocked{return false;}
        if self.rush08.active()&&!self.rush08.can_enter_arena(){return false;}
        let r=self.rooms[self.room].unwrap();let p=self.p;
        let at=[
            p.y<78.&&(p.x-320.).abs()<26.&&mv.y<0.,
            p.x>588.&&(p.y-188.).abs()<26.&&mv.x>0.,
            p.y>305.&&(p.x-320.).abs()<26.&&mv.y>0.,
            p.x<52.&&(p.y-188.).abs()<26.&&mv.x<0.
        ];
        for i in 0..4{
            if at[i]&&r.links&(1<<i)!=0{
                if let Some(to)=Self::neighbor(self.room,i){
                    if let Some(next)=self.rooms[to]{
                        if next.hidden||next.links&(1<<((i+2)%4))==0{continue;}
                        self.begin_corridor_preview119(to,i);
                        self.guard114=0.;self.cancel_impulse115();self.corridor_dir=i as i32;self.corridor_to=to;self.corridor_progress=0.03;self.corridor_lateral=0.;
                        self.dash_time=0.;self.dash_v=Vector2::ZERO;self.bullets.clear();
                        self.p=self.corridor_pos03();return true;
                    }
                }
            }
        }
        false
    }

    fn hints03(&self)->(u8,u8){
        if self.rooms[self.room].is_none(){return(0,0);}
        let mut hints=0u8;let mut found=0u8;
        let r=self.rooms[self.room].unwrap();
        for d in 0..4{
            if let Some(i)=Self::neighbor(self.room,d){
                if let Some(s)=self.rooms[i]{
                    if s.kind==6&&s.links&(1<<((d+2)%4))!=0{
                        if s.hidden && r.links&(1<<d)==0 && self.unlocked {hints|=1<<d;}
                        else if !s.hidden&&r.links&(1<<d)!=0{found|=1<<d;}
                    }
                }
            }
        }
        (hints,found)
    }

    pub(super) fn interact03(&mut self,choice:i32){
        if self.rush08.active(){self.rush_interact09(choice);return;}
        self.dungeon_event=0;
        // A nearby unclaimed mimic corpse is the transaction target, not a
        // chest at room center or a nearby cover object/secret seam.
        if self.world_mimic_claim_near1210(choice){
            if self.rooms[self.room].unwrap().kind==1{self.combat_chest_interact09(choice);}else{self.reward_chest_interact09(choice);}
            return;
        }
        if self.flip_cover_interact110(choice){return;}
        if self.dead||self.win||!self.unlocked||self.corridor_dir>=0{return;}
        // Cracked seams are discovered by exploration, not by opening the map.
        // The player can enter the opened secret branch exactly like any room.
        if choice==0{
            let(hints,_)=self.hints03();
            for d in 0..4 {
                if hints&(1<<d)!=0 && self.p.distance_to(D03_DOOR[d])<36.{
                    if let Some(i)=Self::neighbor(self.room,d){
                        self.rooms[i].as_mut().unwrap().hidden=false;self.connect03(self.room,i);
                        self.dungeon_event=5;return;
                    }
                }
            }
        }
        if self.secret_floor_interact110(choice){return;}
        if self.world_room_interact110(choice){return;}
        if self.risk_interact110(choice){return;}
        let kind=self.rooms[self.room].unwrap().kind;
        // Separate actual physical shop/chest entry points, not old free
        // central interactions. Safe starting room has no selection.
        if kind==0{return;}
        if kind==1 {self.combat_chest_interact09(choice);return;}
        if kind==2 {self.reward_chest_interact09(choice);return;}
        if matches!(kind,3|5|7) {self.shop_interact09(choice);return;}
        let mut r=self.rooms[self.room].unwrap();
        if self.p.distance_to(CENTER)>58. || !(0..3).contains(&choice){return;}
        let ch=choice as usize;let bit=1u8<<ch;
        if r.kind==4{
            if r.cleared{
                self.cleared+=1;if self.floor+1>=MYTHOS_COUNT117 as i32{self.win=true;}
                else{
                    // Six long floors require real respite after the guardian;
                    // retain the health and resource economy instead of a reset.
                    self.hp=(self.hp+if self.floor>=3{3.}else{2.}).min(self.max_hp);
                    self.armor=3.;self.energy=(self.energy+40.).clamp(45.,100.);
                    self.coins+=3+self.floor/4;
                    self.floor+=1;self.generate03();
                }
            }
            return;
        }
        if r.kind==1{return;}
        if (r.kind!=3&&r.loot) || (r.bought&bit)!=0 {self.dungeon_event=7;return;}
        match r.kind{
            6=>match choice{
                0=>{let reward=self.grant_relic03();self.coins+=if reward<0{10}else{5};self.dungeon_event=if reward<0{4}else{2};}
                1=>{if !self.equip_reward_at124(r.offers[1],r.offer_rarity[1],CENTER,true){return;}}
                _=>{self.hp=(self.hp+3.).min(self.max_hp);self.armor=3.;self.energy=(self.energy+45.).min(100.);self.dungeon_event=3;}
            },
            _=>return,
        }
        r.bought|=bit;
        // The three shop stocks are independent; all other reward chambers
        // select exactly one mutually exclusive offer, including after reentry.
        if r.kind==3{r.loot=r.bought==7;}else{r.loot=true;r.bought=7;}
        self.rooms[self.room]=Some(r);
    }

    pub(super) fn teleport03(&mut self,room:i32){
        if self.rush08.active(){return;}
        if room<0||room>=36||!self.unlocked||self.corridor_dir>=0||self.dead||self.win{return;}
        let to=room as usize;
        if to==self.room{return;}
        if let Some(r)=self.rooms[to]{
            if r.visited&&r.cleared&&!r.hidden{self.enter03(to,None);}
        }
    }
    pub(super) fn corridor_data03(&self)->PackedFloat32Array {
        PackedFloat32Array::from(&[if self.corridor_dir>=0{1.}else{0.},self.corridor_dir as f32,self.corridor_progress,self.corridor_lateral,self.corridor_to as f32][..])
    }
    pub(super) fn loot_data03(&self)->PackedInt32Array {
        let r=self.rooms[self.room].unwrap();
        let close=self.unlocked&&self.corridor_dir<0&&!self.dead&&!self.win&&self.p.distance_to(CENTER)<=58. && !matches!(r.kind,0|1|2|3|5|7|8|9|10|11|12|13);
        PackedInt32Array::from(&[r.kind,r.offers[0],r.offer_rarity[0],r.offers[1],r.offer_rarity[1],r.offers[2],r.offer_rarity[2],r.bought as i32,close as i32,self.dungeon_event][..])
    }
    pub(super) fn secret_data03(&self)->PackedInt32Array {
        let(h,f)=self.hints03();PackedInt32Array::from(&[h as i32,f as i32][..])
    }
    pub(super) fn run_order_data04(&self)->PackedInt32Array{PackedInt32Array::from(&self.order[..])}
    pub(super) fn generation_data03(&self)->PackedInt32Array{
        let dep=self.distances03();let mut total=0;let mut visible=0;let mut edges=0;let mut boss=-1;let mut bdepth=-1;let mut maxdepth=-1;
        for i in 0..36{
            if let Some(r)=self.rooms[i]{
                total+=1;if !r.hidden{visible+=1;edges+=r.links.count_ones() as i32;maxdepth=maxdepth.max(dep[i]);}
                if r.kind==4{boss=i as i32;bdepth=dep[i];}
            }
        }
        PackedInt32Array::from(&[total,visible,total-visible,edges/2,boss,bdepth,maxdepth][..])
    }
}

#[cfg(test)]
mod stock1224_tests {
    use super::*;
    #[test]
    fn ordinary_stock_keeps_all_three_slots_without_retired_supply() {
        for depth in 0..36 {
            for id in 0..32 {
                for kind in [3,5,7] {
                    let r=Room{kind,links:0,shape:0,cleared:true,visited:true,loot:false,depth,hidden:false,
                        offers:[0,1,id],offer_rarity:[0,1,1],bought:0};
                    let stock=VaultCore::shop_items09(r).unwrap();
                    assert!(stock.iter().all(|i|(0..=4).contains(&i.kind)&&i.price>0));
                    match kind {
                        3=>{assert_eq!(stock[0].kind,1);assert_eq!(stock[1].kind,if (depth+id)%3==1{4}else{2});assert_eq!((stock[2].kind,stock[2].weapon),(0,id));},
                        5=>assert_eq!(stock.map(|s|s.weapon),r.offers),
                        7=>{assert_eq!(stock[0].kind,3);assert_eq!(stock[1].kind,0);assert_eq!(stock[2].kind,if depth%2==0{1}else{4});},
                        _=>unreachable!(),
                    }
                }
            }
        }
    }
}
