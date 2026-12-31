// Included into enemies04.rs: deterministic campaign-only mini-bosses.
// These are real ordinary-room native actors, never a boss flag or phase.
const MINI_SPAWN1214:f32=0.65;
const MINI_RELEASE1214:f32=0.30;
const MINI_HURT1214:f32=0.15;
fn mini_index1214(k:i32)->usize{(k-100).clamp(0,5) as usize}
fn mini_wind1214(k:i32,attack:i32)->f32{
    let i=mini_index1214(k);
    if attack==0{[0.58,0.65,0.55,0.64,0.60,0.63][i]}
    else{[0.56,0.64,0.65,0.60,0.55,0.65][i]}
}
fn mini_reach1214(k:i32)->f32{[39.,42.,38.,47.,34.,45.][mini_index1214(k)]}
fn mini_speed1214(k:i32)->f32{[57.,48.,55.,62.,50.,58.][mini_index1214(k)]}
fn mini_clear_cover1214(a:Vector2,b:Vector2,cover:&[[f32;4]])->bool{
    cover.iter().all(|c|{
        let p=[c[0],c[1]];let status=c[2] as i32;
        if status>0 {
            let (w,h)=if status==1{(15.,5.)}else{(5.,15.)};
            hitbox119::rect_t([a.x,a.y],[b.x,b.y],[p[0]-w,p[1]-h],[p[0]+w,p[1]+h]).is_none()
        }else{
            let r=if c[3]as i32==2{11.}else{9.5};
            hitbox119::ellipse_t([a.x,a.y],[b.x,b.y],p,[r,r]).is_none()
        }
    })
}
fn mini_hash1214(mut x:u64)->u64{
    x=(x^(x>>30)).wrapping_mul(0xbf58476d1ce4e5b9);
    x=(x^(x>>27)).wrapping_mul(0x94d049bb133111eb);x^(x>>31)
}
impl VaultCore{
    // One stable interior ordinary encounter per floor. Never select start,
    // a shop, chest, authored risk/challenge, hidden room or the actual boss.
    // Pure seed/floor/room geometry; visits/deaths/RNG cannot relocate it.
    pub(super) fn miniboss_room1214_impl(&self)->Option<usize>{
        if self.rush08.active()||self.world_branch_active124(){return None;}
        let biome=self.order.get(self.floor.max(0)as usize).copied().unwrap_or(-1);
        if !(4..=9).contains(&biome){return None;}
        let boss_depth=self.rooms.iter().flatten().find(|r|r.kind==4).map_or(8,|r|r.depth);
        let seed=(self.seed as u64)^(self.floor as u64+1).wrapping_mul(0xd1b54a32d192ed03);
        let preference=|i:usize,r:&Room|->(i32,u64){
            let middle=r.depth>=3&&r.depth*4>=boss_depth&&r.depth*4<=boss_depth*3;
            (if middle{0}else if r.depth>=3{1}else{2},mini_hash1214(seed^(i as u64+1).wrapping_mul(0x9e3779b97f4a7c15)))
        };
        self.rooms.iter().enumerate().filter_map(|(i,r)|r.as_ref().map(|r|(i,r)))
            .filter(|(_,r)|r.kind==1&&!r.hidden&&r.depth>=2)
            .min_by_key(|(i,r)|preference(*i,r)).map(|(i,_)|i)
    }
    pub(super) fn try_miniboss_spawn1214(&mut self)->bool{
        if self.wave!=1||self.unlocked||self.miniboss_room1214_impl()!=Some(self.room){return false;}
        if self.rooms[self.room].is_none_or(|r|r.kind!=1||r.cleared){return false;}
        // Place before ordinary formation so the larger collision body is respected.
        let k=100+self.biome03()-4;
        let radius=miniboss_radius1214(k);
        let Some(p)=self.choose_spawn03(radius,108.).or_else(||self.choose_spawn03(radius,78.)) else{return false;};
        let mut e=self.make_enemy03(p,0,false,false);
        e.k=k;
        e.hp*=[3.7,4.0,3.55,3.55,3.9,3.8][mini_index1214(k)];
        e.max=e.hp;e.attack=-2;e.wind=MINI_SPAWN1214;e.cool=0.5;
        e.aim=p.direction_to(self.p);if e.aim.length()<0.1{e.aim=Vector2::DOWN;}
        e.anchor=p;e.follow_total=0.;self.enemies.push(e);true
    }
    fn miniboss_emit1214(&mut self,e:Enemy,dir:Vector2,speed:f32,damage:f32){
        let dir=dir.normalized_or_zero();if dir.length()<0.1{return;}
        let at=self.cap_end03(e.p,dir,miniboss_radius1214(e.k)+1.,2.);
        let before=self.bullets.len();
        self.bullet(at,dir,speed,damage,true,self.biome03()*4+2);
        if self.bullets.len()>before{self.bullets[before].variant=e.k as u8;self.bullets[before].reflect_art1210=e.k;self.bullets[before].life=3.0;}
    }
    fn miniboss_release1214(&mut self,e:Enemy){
        if e.attack!=1{return;}
        let i=mini_index1214(e.k);
        let distance=e.p.distance_to(self.p);
        let a=e.aim;
        let speed=[143.,159.,131.,119.,127.,145.][i]+self.level03()*2.2;
        let damage=[0.92,1.0,0.90,0.86,0.92,1.0][i];
        match i{
            // Drowned brine sentinel: narrow salt fan.
            0|4=>{let n=if i==0{5}else{3};let spacing=if i==0{0.20}else{0.29};
                for j in 0..n{self.miniboss_emit1214(e,a.rotated((j as f32-(n-1)as f32*0.5)*spacing),speed,damage);}}
            // Tomb scarab volley: two staggered lanes, one central dart.
            1=>for j in 0..5{self.miniboss_emit1214(e,a.rotated((j as f32-2.)*0.17),speed+if j%2==0{10.}else{-12.},damage);},
            // Orbiting prism shards break into a radial starburst, leaving two
            // broad escape arcs (the exact marked aim does not track the player).
            2=>for j in 0..8{if j==2||j==6{continue;}self.miniboss_emit1214(e,a.rotated(j as f32*TAU03/8.),speed,damage);},
            // Grove burst: a slow cloud of spores in a broad, dodgeable fan.
            3=>for j in 0..5{self.miniboss_emit1214(e,a.rotated((j as f32-2.)*0.32),speed+(j%2)as f32*8.,damage);},
            // Chaotic idol: broken ring with wide escape slots, not a full wall.
            _=>for j in 0..9{if j==2||j==6||j==7{continue;}self.miniboss_emit1214(e,a.rotated((j as f32+0.2)*TAU03/9.),speed,damage);},
        }
        let _=distance;
    }
    fn miniboss_prepare1214(&mut self,e:&mut Enemy,attack:i32,dir:Vector2){
        let i=mini_index1214(e.k);
        e.attack=attack;e.wind=mini_wind1214(e.k,attack);e.motion=0.;
        e.aim=dir.normalized_or_zero();if e.aim.length()<0.1{e.aim=Vector2::DOWN;}
        e.anchor=e.p;e.serial=e.serial.wrapping_add(1);e.follow_total=0.;
        if attack==0{
            // Actual warning sector becomes the actual damaging sector; no
            // visual timer or hidden second hit. Aim and origin are locked.
            let half=[0.82,0.70,0.77,1.02,0.67,0.92][i];
            self.sector03(100+i as i32,e.p,e.aim,mini_reach1214(e.k),half,e.wind,0.14,0.92,e.z);
        }else{
            // Harmless visible circle warns of the actual upcoming volley.
            self.disk03(106+i as i32,e.p,[18.,17.,21.,20.,17.,22.][i],e.wind,0.04,0.,e.z);
        }
    }
    fn miniboss_tick1214(&mut self,e:&mut Enemy,d:f32,positions:&[(Vector2,u32,bool,i32)]){
        let radius=miniboss_radius1214(e.k);
        let frozen=e.slow>0.;e.slow=(e.slow-d).max(0.);e.flash=(e.flash-d).max(0.);
        e.follow_total=0.;
        if e.attack==-2 {
            e.wind=(e.wind-d).max(0.);
            if e.wind<=0.{e.attack=-1;e.cool=0.55;}
            return;
        }
        // Telegraph/release is committed. A hit can flash but not displace
        // the actor's locked attack origin or cancel an attack.
        if e.wind>0.{
            e.push114=Vector2::ZERO;e.wind=(e.wind-d).max(0.);
            if e.wind<=0.{self.miniboss_release1214(*e);e.motion=MINI_RELEASE1214;}
            return;
        }
        if e.motion>0.{
            e.push114=Vector2::ZERO;e.motion=(e.motion-d).max(0.);
            if e.motion<=0.{e.attack=-1;e.cool=1.30+self.rng.unit()*0.22;}
            return;
        }
        let prev=e.p;
        if e.push114.length_squared()>0.03 {
            let step=e.push114*(1.-(-d*19.).exp());
            e.p=self.move_at(e.p,step,radius);e.push114-=step;
        }
        let delta=self.p-e.p;let dist=delta.length();
        let dir=if dist>0.01{delta/dist}else{e.aim};
        e.cool=(e.cool-d*if frozen{0.72}else{1.}).max(0.);
        let melee_next=e.serial%2==0;
        let reach=mini_reach1214(e.k);
        let clear=self.room_ray_clear112(e.p,self.p,&Self::obstacles03(self.shape()),false);
        if e.cool<=0.&&clear&&self.room_active_wind112()<self.room_wind_cap112()
            &&self.bullets.iter().filter(|b|b.hostile&&b.life>0.).count()<38 {
            let near=dist<=reach-4.;
            if near&&(melee_next||dist<=25.){self.miniboss_prepare1214(e,0,dir);return;}
            if dist<=218.&&(!melee_next||dist>112.){self.miniboss_prepare1214(e,1,dir);return;}
        }
        let ideal=if melee_next{reach-8.}else{72.};
        let mut steering=if dist>ideal+8.{dir}else if dist<ideal-13.{-dir*0.68}else{perp03(dir)*if e.z&1==0{0.38}else{-0.38}};
        for (p,z,_,k) in positions{
            if *z==e.z{continue;}
            let delta=e.p-*p;let dd=delta.length();let gap=radius+if miniboss_kind1214(*k){miniboss_radius1214(*k)}else{10.};
            if dd>0.01&&dd<gap{steering+=delta/dd*(1.-dd/gap)*0.92;}
        }
        let speed=mini_speed1214(e.k)+self.level03()*1.7;
        if steering.length()>0.01 {
            let step=steering.normalized_or_zero()*speed*d*if frozen{0.65}else{1.};
            let q=self.steer03(e.p,step,radius,e.z);
            // Do not body-trap the hero. Collision/contact remains fair and
            // there is no invisible automatic damage from pure proximity.
            if q.distance_to(self.p)>=e.p.distance_to(self.p).min(radius+8.){e.p=q;}
        }
        let movement=e.p-prev;e.follow_total=movement.length()/d.max(0.001);
        if movement.length()>0.07{e.aim=movement.normalized_or_zero();}
        else if e.cool<0.25{e.aim=dir;}
    }
    pub(super) fn miniboss_data1214_impl(&self)->PackedFloat32Array{
        if self.corridor_dir>=0||self.rush08.active(){return PackedFloat32Array::new();}
        let mut v=vec![];
        for e in self.enemies.iter().filter(|e|e.hp>0.&&miniboss_kind1214(e.k)){
            let (state,age,total)=if e.attack==-2{(4,MINI_SPAWN1214-e.wind,MINI_SPAWN1214)}
                else if e.wind>0.{let t=mini_wind1214(e.k,e.attack);(1,t-e.wind,t)}
                else if e.motion>0.{(2,MINI_RELEASE1214-e.motion,MINI_RELEASE1214)}
                else if e.flash>0.{(3,(MINI_HURT1214-e.flash).max(0.),MINI_HURT1214)}
                else{(0,0.,0.)};
            v.extend([e.z as f32,e.k as f32,self.biome03()as f32,e.p.x,e.p.y,e.hp,e.max,e.aim.x,e.aim.y,
                state as f32,e.attack as f32,age.max(0.),total,e.serial as f32,miniboss_radius1214(e.k),e.follow_total]);
        }
        PackedFloat32Array::from(v.as_slice())
    }
    pub(super) fn miniboss_reward1214(&mut self,p:Vector2){
        // Native ordinary defeat still runs exactly once; a rare stronger
        // enemy adds a small tangible reward but not a free full heal.
        for (offset,kind) in [(Vector2::new(-8.,0.),0),(Vector2::new(8.,0.),0),(Vector2::new(0.,6.),1)]{
            let q=p+offset;self.push_drop129(if self.valid(q,3.){q}else{p},kind);
        }
        if self.rng.range(8)==0 {
            let q=p+Vector2::new(0.,-7.);self.push_drop129(if self.valid(q,3.){q}else{p},2);
        }
    }
}
