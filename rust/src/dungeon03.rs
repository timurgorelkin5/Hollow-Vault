use super::*;
use std::collections::VecDeque;

const D03_START: usize = 14;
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
        Room{
            kind, links, depth,
            shape:if kind==1{1+self.rng.range(11) as i32}else{0},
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

    fn rarity_roll03(&mut self,bonus:i32)->i32{
        // Luck rises each floor, but the highest grade stays uncommon.
        let roll=self.rng.range(100) as i32+5*self.floor+bonus;
        if roll>=106{3}else if roll>=85{2}else if roll>=57{1}else{0}
    }

    fn make_offers03(&mut self,kind:i32)->([i32;3],[i32;3]){
        let mut ids=[-1;3];let mut rares=[0;3];
        match kind {
            0=>{ids[0]=6+self.rng.range(4) as i32;rares[0]=self.rarity_roll03(0);}
            3=>{ids[2]=self.rng.range(10) as i32;rares[2]=self.rarity_roll03(16).max(1);}
            5=>{
                let mut pool:Vec<i32>=(0..10).filter(|x|!self.weapon.contains(x)).collect();
                for i in 0..3{let n=self.rng.range(pool.len());ids[i]=pool.swap_remove(n);rares[i]=self.rarity_roll03(8+i as i32*8);}
                rares[1]=rares[1].max(1);
            }
            6|7=>{ids[1]=self.rng.range(10) as i32;rares[1]=self.rarity_roll03(33).max(if kind==7{2}else{1});}
            _=>{}
        }
        (ids,rares)
    }

    fn assign_special03(&mut self, at:usize, kind:i32){
        let (offers,offer_rarity)=self.make_offers03(kind);
        if let Some(r)=self.rooms[at].as_mut(){
            r.kind=kind;r.shape=0;r.cleared=kind!=1&&kind!=4;r.loot=false;
            r.offers=offers;r.offer_rarity=offer_rarity;r.bought=0;
        }
    }

    pub(super) fn generate03(&mut self){
        self.rooms=[None;36];self.room=D03_START;
        self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;self.dungeon_event=0;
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
        let mut side:Vec<usize>=visible.iter().copied().filter(|i|*i!=D03_START&&*i!=boss&&!critical.contains(i)).collect();
        let mut main:Vec<usize>=visible.iter().copied().filter(|i|*i!=D03_START&&*i!=boss&&critical.contains(i)).collect();
        for i in(1..side.len()).rev(){let j=self.rng.range(i+1);side.swap(i,j);}
        for i in(1..main.len()).rev(){let j=self.rng.range(i+1);main.swap(i,j);}
        main.extend(side);
        // Diverse special rooms: one shop, one altar, two weapons, one or two
        // treasuries. A reward room never randomly becomes an enemy encounter.
        let special=[3,5,2,7,5,2];
        let n=if visible_goal>=21{6}else{5};
        for k in 0..n{if let Some(i)=main.pop(){self.assign_special03(i,special[k]);}}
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
        self.enter03(D03_START,None);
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
            _=>vec![(100.,102.,118.,25.),(422.,102.,118.,25.),(100.,252.,118.,25.),(422.,252.,118.,25.),(254.,128.,28.,25.),(357.,224.,28.,25.)],
        }
    }

    pub(super) fn valid03(&self,p:Vector2,r:f32)->bool{
        if !p.x.is_finite()||!p.y.is_finite(){return false;}
        if p.x<38.+r||p.x>602.-r||p.y<65.+r||p.y>318.-r{return false;}
        let shape=if let Some(room)=self.rooms[self.room]{room.shape}else{0};
        !Self::obstacles03(shape).iter().any(|&(x,y,w,h)|p.x>x-r&&p.x<x+w+r&&p.y>y-r&&p.y<y+h+r)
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
        if r>=36{return;}
        if self.rooms[r].map(|r|r.hidden).unwrap_or(true){return;}
        self.room=r;self.bullets.clear();self.enemies.clear();self.drops.clear();
        self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;
        let room=self.rooms[r].as_mut().unwrap();room.visited=true;
        self.p=d.map(|i|D03_ARRIVAL[i.min(3)]).unwrap_or(CENTER);
        self.unlocked=room.cleared;self.wave=if room.cleared{0}else{1};
        self.waves=if room.cleared{0}else if room.kind==4{1}else{1+(self.rng.range(if self.floor>=2{3}else{2}) as i32)};
        self.populate_crates03();
        self.setup_traps03();
        if !self.unlocked{self.spawn_wave();}
    }

    fn corridor_pos03(&self)->Vector2{
        let d=self.corridor_dir.clamp(0,3) as usize;
        let p=self.corridor_progress.clamp(0.,1.);
        let center=match d{
            0=>Vector2::new(320.,296.-220.*p),
            1=>Vector2::new(64.+512.*p,188.),
            2=>Vector2::new(320.,76.+220.*p),
            _=>Vector2::new(576.-512.*p,188.),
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
            // Normal speed in vertical passage, slightly quicker pan along a
            // long horizontal passage. It remains manual in both directions.
            let duration=if dir%2==0{1.9}else{2.25};
            self.corridor_progress+=forward*dt/duration;
            if self.corridor_progress>=1.{
                let target=self.corridor_to;self.enter03(target,Some(dir));
            }else if self.corridor_progress<=0.&&forward<0. {
                // Step out on the original side; never re-enter or respawn the
                // previous room just because the user changes their mind.
                self.p=D03_ARRIVAL[(dir+2)%4];
                self.corridor_dir=-1;self.corridor_to=0;self.corridor_progress=0.;self.corridor_lateral=0.;
            }else{
                self.corridor_progress=self.corridor_progress.clamp(0.,1.);
                self.p=self.corridor_pos03();
            }
            return true;
        }
        if !self.unlocked{return false;}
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
                        self.corridor_dir=i as i32;self.corridor_to=to;self.corridor_progress=0.03;self.corridor_lateral=0.;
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
        self.dungeon_event=0;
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
        let mut r=self.rooms[self.room].unwrap();
        if self.p.distance_to(CENTER)>58. || !(0..3).contains(&choice){return;}
        let ch=choice as usize;let bit=1u8<<ch;
        if r.kind==4{
            if r.cleared{
                self.cleared+=1;if self.floor>=3{self.win=true;}
                else{self.floor+=1;self.generate03();}
            }
            return;
        }
        if r.kind==1{return;}
        if (r.kind!=3&&r.loot) || (r.bought&bit)!=0 {self.dungeon_event=7;return;}
        match r.kind{
            0=>match choice{
                0=>{self.equip_weapon03(1,r.offers[0],r.offer_rarity[0]);self.dungeon_event=1;}
                1=>{self.max_hp=(self.max_hp+1.).min(12.);self.hp=self.max_hp;self.dungeon_event=3;}
                _=>{let _=self.grant_relic03();self.dungeon_event=2;}
            },
            2=>match choice{
                0=>{if self.grant_relic03()<0{self.coins+=6;self.dungeon_event=4;}else{self.dungeon_event=2;}},
                1=>{self.coins+=7+self.floor*2;self.dungeon_event=4;},
                _=>{self.hp=(self.hp+2.).min(self.max_hp);self.armor=3.;self.energy=(self.energy+30.).min(100.);self.dungeon_event=3;}
            },
            3=>match choice{
                0=>{if self.coins<5{self.dungeon_event=6;return;}self.coins-=5;self.hp=(self.hp+3.).min(self.max_hp);self.dungeon_event=3;}
                1=>{if self.coins<3{self.dungeon_event=6;return;}self.coins-=3;self.energy=(self.energy+50.).min(100.);self.dungeon_event=8;}
                _=>{if self.coins<8{self.dungeon_event=6;return;}self.coins-=8;self.equip_weapon03(self.slot as i32,r.offers[2],r.offer_rarity[2]);self.dungeon_event=1;}
            },
            5=>{self.equip_weapon03(self.slot as i32,r.offers[ch],r.offer_rarity[ch]);self.dungeon_event=1;},
            6=>match choice{
                0=>{let reward=self.grant_relic03();self.coins+=if reward<0{10}else{5};self.dungeon_event=if reward<0{4}else{2};}
                1=>{self.equip_weapon03(self.slot as i32,r.offers[1],r.offer_rarity[1]);self.dungeon_event=1;}
                _=>{self.hp=(self.hp+3.).min(self.max_hp);self.armor=3.;self.energy=(self.energy+45.).min(100.);self.dungeon_event=3;}
            },
            7=>match choice{
                0=>{if self.coins<6{self.dungeon_event=6;return;}let rel=self.grant_relic03();if rel<0{self.dungeon_event=7;return;}self.coins-=6;self.dungeon_event=2;}
                1=>{if self.max_hp<2.1{self.dungeon_event=6;return;}self.max_hp-=1.;self.hp=self.hp.min(self.max_hp);self.equip_weapon03(self.slot as i32,r.offers[1],r.offer_rarity[1]);self.dungeon_event=1;}
                _=>{if self.energy<35.{self.dungeon_event=6;return;}self.energy-=35.;self.hp=(self.hp+3.).min(self.max_hp);self.armor=(self.armor+1.).min(3.);self.dungeon_event=3;}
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
        let close=self.unlocked&&self.corridor_dir<0&&!self.dead&&!self.win&&self.p.distance_to(CENTER)<=58. && r.kind!=1;
        PackedInt32Array::from(&[r.kind,r.offers[0],r.offer_rarity[0],r.offers[1],r.offer_rarity[1],r.offers[2],r.offer_rarity[2],r.bought as i32,close as i32,self.dungeon_event][..])
    }
    pub(super) fn secret_data03(&self)->PackedInt32Array {
        let(h,f)=self.hints03();PackedInt32Array::from(&[h as i32,f as i32][..])
    }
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
