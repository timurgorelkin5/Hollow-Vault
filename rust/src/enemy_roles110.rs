// Included by enemies04.rs. Ordinary room specialists only; boss/minion
// behavior and the actors stride8 packet are unchanged. The separate state
// is keyed to the native enemy serial z, so removing/reordering enemies
// cannot attach a shield or heal to the wrong creature.
#[derive(Clone,Copy)]
pub(super) struct EliteState110{
    z:u32,role:i32,shield:f32,shield_max:f32,facing:Vector2,
    target:Vector2,target_z:u32,uses:i32,flash:f32,
    left:f32,total:f32,action:i32,
}
const ROLE_ATTACK110:i32=1200;
fn role_scope110(e:&Enemy)->bool{!e.boss&&(1..=5).contains(&e.phase)}
fn ordinary_dash_speed110(b:i32,f:f32)->f32{
    if b<=3{(if b==3{280.}else if b==2{267.}else{244.})+f*11.}
    else{(match b{4=>270.,5=>277.,6=>264.,7=>257.,8=>246.,_=>275.})+f*10.}
}
impl VaultCore{
    fn specialist_room110(&self)->bool{
        !self.rush08.active()&&self.rooms[self.room].is_some_and(|r|r.kind==1)
    }
    fn register_specialist110(&mut self,e:&mut Enemy,role:i32){
        if !self.specialist_room110()||!(1..=5).contains(&role){return;}
        e.phase=role;
        let shield=if role==1{6.2+self.level03()*0.9}else{0.};
        let uses=match role{2=>3,4=>2,_=>-1};
        let facing=(self.p-e.p).normalized_or_zero();
        self.elite110.push(EliteState110{z:e.z,role,shield,shield_max:shield,
            facing:if facing.length()>0.01{facing}else{Vector2::RIGHT},
            target:e.p,target_z:0,uses,flash:0.,left:0.,total:0.,action:0});
    }
    pub(super) fn profile_specialist110(&mut self,e:&mut Enemy,i:usize,count:usize){
        if count<3||!self.specialist_room110(){return;}
        let room=self.rooms[self.room].unwrap();
        let mut h=(self.seed as u64).wrapping_mul(0xbf58476d1ce4e5b9)
            ^(self.room as u64).wrapping_mul(0x9e3779b97f4a7c15)
            ^(self.floor as u64).wrapping_mul(0x94d049bb133111eb)
            ^(self.wave as u64).wrapping_mul(0xd1b54a32d192ed03);
        h^=h>>31;h=h.wrapping_mul(0xbf58476d1ce4e5b9);h^=h>>27;
        let sig=h as usize;
        let eligible=if self.floor==0{room.depth>=2&&(sig%3==0||self.wave>=2)}
            else if self.floor<4{room.depth>=2||self.wave>=2}else{true};
        // Profile encounters are already highly coordinated by layout and
        // wave cadence: cap at one specialist per wave, never add extra actors.
        if !eligible||i!=sig%count{return;}
        e.hp*=ELITE_HP103;e.max=e.hp;e.cool+=0.18;
        self.register_specialist110(e,self.role_pair110(sig).0);
    }
    fn role_pair110(&self,sig:usize)->(i32,i32){
        let first=if self.floor==0{[1,5][(sig>>3)%2]}
            else if self.floor<3{[1,2,3,5][(sig>>3)%4]}
            else{[1,2,3,4,5][(sig>>3)%5]};
        // Two veterans only on selected deep later waves. They are distinct
        // complementary specialists, never two healing/summoning loops.
        let second=match first{1=>if sig&8==0{2}else{5},2=>1,3=>5,4=>if sig&8==0{1}else{3},_=>3};
        (first,second)
    }
    pub(super) fn clear_roles110(&mut self){self.elite110.clear();}
    fn role_index110(&self,z:u32)->Option<usize>{self.elite110.iter().position(|m|m.z==z)}
    fn tick_roles110(&mut self,d:f32){
        let es=&self.enemies;let p=self.p;
        self.elite110.retain(|m|es.iter().any(|e|e.z==m.z&&e.hp>0.));
        for m in &mut self.elite110{
            m.flash=(m.flash-d).max(0.);m.left=(m.left-d).max(0.);
            let Some(e)=es.iter().find(|e|e.z==m.z) else{continue};
            if m.role==1&&m.shield>0.{
                let target=p-e.p;if target.length()>0.01{
                    let a=m.facing.angle();let want=target.angle();
                    let delta=(want-a+std::f32::consts::PI).rem_euclid(TAU03)-std::f32::consts::PI;
                    // Player can genuinely circle behind the shield. It cannot
                    // snap to a flanking dash or arbitrary projectile origin.
                    m.facing=unit03(a+delta.clamp(-1.75*d,1.75*d));
                }
            }
            if m.left<=0.&&m.action==2{m.action=3;}
            if e.cool<=0.&&e.wind<=0.&&e.motion<=0.&&m.left<=0.{m.action=0;}
        }
    }
    pub(super) fn absorb_elite_shield110(&mut self,index:usize,damage:f32,origin:Vector2)->f32{
        if index>=self.enemies.len()||self.enemies[index].boss||self.enemies[index].phase!=1{return damage;}
        let e=self.enemies[index];let Some(i)=self.role_index110(e.z) else{return damage;};
        let m=self.elite110[i];
        let v=origin-e.p;
        // Front 104 degrees. Side/back attacks, nearby radial/point impacts
        // and a broken shield deal the normal HP damage.
        if m.shield<=0.||v.length()<1.||v.normalized_or_zero().dot(m.facing)<0.61566{return damage;}
        let absorbed=damage.max(0.).min(m.shield);
        if absorbed<=0.{return damage;}
        let broke=m.shield-absorbed<=0.001;
        let t=&mut self.elite110[i];t.shield=(t.shield-absorbed).max(0.);t.flash=if broke{0.48}else{0.24};
        self.fx03(e.p,origin,23,if broke{0.40}else{0.23},absorbed);
        (damage-absorbed).max(0.)
    }
    fn healer_target110(&self,e:Enemy)->Option<Enemy>{
        let obs=Self::obstacles(self.shape());let mut best=None;let mut score=1.1;
        for a in &self.enemies{
            if a.hp<=0.||a.boss||miniboss_kind1214(a.k)||a.z==e.z||a.max-a.hp<1.1||e.p.distance_to(a.p)>145.||!Self::clear_segment03(e.p,a.p,&obs){continue;}
            let value=a.hp/a.max;
            if value<score{best=Some(*a);score=value;}
        }
        best
    }
    fn elite_ready110(&self,e:Enemy,d:f32)->bool{
        if !role_scope110(&e)||!self.specialist_room110(){return false;}
        let Some(i)=self.role_index110(e.z) else{return false;};
        match e.phase{
            2=>self.elite110[i].uses>0&&self.healer_target110(e).is_some(),
            3=>d<=155.,
            4=>d<=225.&&self.elite110[i].uses>0&&self.enemies.iter().filter(|a|a.hp>0.&&!a.boss).count()<18,
            5=>d<=220.,
            _=>false,
        }
    }
    fn elite_steering110(&self,e:Enemy,d:f32,dir:Vector2)->Option<(Vector2,f32)>{
        if !role_scope110(&e)||!self.specialist_room110(){return None;}
        let f=self.level03();let side=perp03(dir)*(if e.z&1==0{1.}else{-1.});
        let away=|near:f32,far:f32|if d<near{-1.}else if d>far{1.}else{0.};
        match e.phase{
            1=>{
                // Shield-bearer physically guards the nearest healer/summoner
                // or suppression specialist instead of marching alone.
                if let Some(a)=self.enemies.iter().filter(|a|a.hp>0.&&!a.boss&&a.z!=e.z&&matches!(a.phase,2|4|5)&&a.p.distance_to(e.p)<165.)
                    .min_by(|a,b|a.p.distance_to(e.p).total_cmp(&b.p.distance_to(e.p))){
                    let guard=a.p+(self.p-a.p).normalized_or_zero()*43.;
                    Some(((guard-e.p).normalized_or_zero()*0.9+dir*away(34.,107.)*0.38,29.+f*3.1))
                }else{None}
            },
            2=>{
                let active=self.role_index110(e.z).is_some_and(|i|self.elite110[i].uses>0);
                if !active||!self.enemies.iter().any(|a|a.hp>0.&&!a.boss&&a.z!=e.z){return None;}
                if let Some(a)=self.healer_target110(e){
                    let rear=a.p+(a.p-self.p).normalized_or_zero()*36.;
                    Some(((rear-e.p).normalized_or_zero()*0.75+dir*away(74.,170.)*0.42,27.+f*2.8))
                }else{Some((dir*away(96.,148.)+side*0.37,24.+f*2.7))}
            },
            3=>Some((dir*away(42.,105.)+side*0.88,48.+f*3.9)),
            4=>if self.role_index110(e.z).is_some_and(|i|self.elite110[i].uses>0){Some((dir*away(104.,161.)+side*0.35,23.+f*2.6))}else{None},
            5=>Some((dir*away(108.,162.)+side*0.63,31.+f*3.0)),
            _=>None,
        }
    }
    fn plan_flank110(&self,e:Enemy,side_sign:f32)->Option<Vector2>{
        let dir=(self.p-e.p).normalized_or_zero();if dir.length()<0.1{return None;}
        let wanted=self.p+perp03(dir)*side_sign*70.-dir*26.;
        let to=(wanted-e.p).normalized_or_zero();let mut best=None;let mut score=0.;
        for off in [0.,0.46,-0.46,0.90,-0.90,1.2,-1.2]{
            let v=to.rotated(off);
            let q=self.cap_end03(e.p,v,88.,8.);
            let travel=q.distance_to(e.p);
            if travel<26.||q.distance_to(self.p)<25.{continue;}
            let benefit=travel-wanted.distance_to(q)*0.28;
            if benefit>score{score=benefit;best=Some(q);}
        }
        best
    }
    fn prepare_elite110(&mut self,e:&mut Enemy)->bool{
        if !role_scope110(e)||!self.specialist_room110()||e.phase==1{return false;}
        let Some(i)=self.role_index110(e.z) else{return false;};
        let state=self.elite110[i];let f=self.level03();
        // Keep the familiar native attack as the alternating beat. The
        // healer can cast whenever an injured ally genuinely needs it.
        if e.phase!=2&&e.serial%2==1&&self.native_enemy_ready110(*e,e.p.distance_to(self.p)){return false;}
        let (target,target_z,warn)=match e.phase{
            2=>{
                if state.uses==0{return false;}
                let Some(a)=self.healer_target110(*e) else{return false;};
                (a.p,a.z,(0.89*self.time_factor03()).max(0.69))
            },
            3=>{
                let side=if (e.z+e.serial)&2==0{1.}else{-1.};
                let Some(q)=self.plan_flank110(*e,side) else{
                    if self.native_enemy_ready110(*e,e.p.distance_to(self.p)){return false;}
                    e.cool=0.28;return true;
                };
                (q,0,(0.68*self.time_factor03()).max(0.56))
            },
            4=>{
                let count=self.enemies.iter().filter(|a|a.hp>0.&&!a.boss).count();
                if state.uses==0||count>=18{return false;}
                let Some(q)=self.choose_spawn03(9.,68.) else{
                    if self.native_enemy_ready110(*e,e.p.distance_to(self.p)){return false;}
                    e.cool=0.38;return true;
                };
                (q,0,(1.02*self.time_factor03()).max(0.76))
            },
            5=>(self.p,0,(0.84*self.time_factor03()).max(0.66)),
            _=>return false,
        };
        e.attack=ROLE_ATTACK110+e.phase;e.wind=warn;e.anchor=target;e.aim=(target-e.p).normalized_or_zero();
        if e.aim.length()<0.01{e.aim=Vector2::RIGHT;}
        e.serial=e.serial.wrapping_add(1);
        let m=&mut self.elite110[i];m.target=target;m.target_z=target_z;m.action=1;m.total=warn;m.left=warn;m.flash=0.;
        let _=f;true
    }
    fn finish_elite110(&mut self,e:&mut Enemy)->bool{
        if !(ROLE_ATTACK110+2..=ROLE_ATTACK110+5).contains(&e.attack){return false;}
        let Some(i)=self.role_index110(e.z) else{e.attack=-1;e.wind=0.;e.cool=0.8;return true;};
        let state=self.elite110[i];let f=self.level03();let b=self.biome03();
        let mut active=0.32;let mut consumed=false;let mut target=state.target;
        match e.attack-ROLE_ATTACK110{
            2=>{
                let obs=Self::obstacles(self.shape());
                if state.uses>0 {
                    if let Some(a)=self.enemies.iter_mut().find(|a|a.z==state.target_z&&a.z!=e.z&&a.hp>0.&&!a.boss&&a.p.distance_to(e.p)<155.&&Self::clear_segment03(e.p,a.p,&obs)){
                        let heal=(3.1+f*0.26).min(a.max*0.22).min((a.max-a.hp).max(0.));
                        if heal>0.02{a.hp+=heal;target=a.p;consumed=true;self.fx03(e.p,target,24,0.42,heal);}
                    }
                }
                active=0.42;e.cool=2.1;
            },
            3=>{
                let travel=e.p.distance_to(e.anchor);
                e.motion=if travel>4.{travel/ordinary_dash_speed110(b,f)+0.025}else{0.};
                target=e.anchor;active=(travel/(ordinary_dash_speed110(b,f)*mob_move_pace103(e))+0.12).max(0.22);
                self.fx03(e.p,target,26,active,travel);e.cool=0.66;
            },
            4=>{
                let n=self.enemies.iter().filter(|a|a.hp>0.&&!a.boss).count();
                // The player can deny a cast by standing beside its target.
                // No teleporting a reinforcement elsewhere behind the hero.
                if state.uses>0&&n<18&&self.free_spawn03(target,9.,47.){
                    let k=(e.k+1)%3;let mut minion=self.make_enemy03(target,k,false,false);
                    minion.hp=(minion.hp*0.88).max(13.6*0.70);minion.max=minion.hp;minion.cool+=0.60;minion.phase=0;
                    self.enemies.push(minion);consumed=true;
                    self.fx03(target,target,25,0.50,k as f32);
                }
                active=0.50;e.cool=2.0;
            },
            5=>{
                self.fan03(*e,e.aim,5,0.245,140.+f*5.2,0.92,2);
                self.fx03(e.p,e.p+e.aim*28.,27,0.28,5.);
                target=e.p+e.aim*90.;active=0.28;e.cool=(1.58*self.time_factor03()/mob_recovery_pace103(e)).max(0.88);
            },
            _=>{},
        }
        let m=&mut self.elite110[i];if consumed&&m.uses>0{m.uses-=1;}
        m.target=target;m.action=2;m.left=active;m.total=active;m.flash=active;
        e.wind=0.;e.attack=-1;true
    }
    pub(super) fn elite_data110_impl(&self)->PackedFloat32Array{
        let mut v=Vec::with_capacity(self.elite110.len()*16);
        for (i,e) in self.enemies.iter().enumerate(){
            if e.boss||!(1..=6).contains(&e.phase)||e.hp<=0.{continue;}
            if let Some(m)=self.elite110.iter().find(|m|m.z==e.z){
                let casting=e.attack>=ROLE_ATTACK110+2&&e.attack<=ROLE_ATTACK110+5&&e.wind>0.;
                let active=m.action==2&&m.left>0.||e.phase==3&&e.motion>0.;
                let action=if casting{1}else if active{2}else if e.cool>0.{3}else{0};
                let left=if casting{e.wind}else if active{m.left.max(e.motion)}else if action==3{e.cool}else{0.};
                v.extend([i as f32,e.z as f32,m.role as f32,e.p.x,e.p.y,m.shield,m.shield_max,m.facing.x,m.facing.y,
                    action as f32,left,m.total.max(left),m.target.x,m.target.y,m.uses as f32,m.flash]);
            }else if e.phase==6{
                // Story module owns the optional champion and its extra data.
                // It appears through the exact same actor index and native z.
                let a=if e.wind>0.{1}else if e.motion>0.{2}else if e.cool>0.{3}else{0};
                let left=if a==1{e.wind}else if a==2{e.motion}else if a==3{e.cool}else{0.};
                v.extend([i as f32,e.z as f32,6.,e.p.x,e.p.y,0.,0.,e.aim.x,e.aim.y,a as f32,left,left,e.anchor.x,e.anchor.y,-1.,e.flash]);
            }
        }
        PackedFloat32Array::from(v.as_slice())
    }
}
