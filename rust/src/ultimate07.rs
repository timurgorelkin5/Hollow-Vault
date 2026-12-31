use super::*;

// Hero ultimates: real combat actions on the same enemy, projectile,
// collision and damage model as the original arsenal.
const MAX_ULT07:f32=100.0;
const TIME_KAIN07:&[f32]=&[0.10,0.45,0.80,1.15,1.50,1.85];
const TIME_SERA07:&[f32]=&[0.10,0.23,0.36,0.49,0.62,0.75,0.88,1.01,1.14,1.27,1.40,1.53,1.66];
const TIME_VEYL07:&[f32]=&[0.10,0.48,0.92,1.42,1.95,2.40];
const TIME_BRAN07:&[f32]=&[0.38];
const TIME_REN07:&[f32]=&[0.18,0.49,0.80,1.11];

impl VaultCore {
    fn combat_room07(&self)->bool{
        self.rooms.get(self.room).and_then(|r|*r).map(|r|matches!(r.kind,1|4)).unwrap_or(false)
    }
    pub(super) fn reset_ultimate07(&mut self){
        self.ult_charge07=0.;self.ult_left07=0.;self.ult_total07=0.;self.ult_aim07=Vector2::RIGHT;
        self.ult_origin07=self.p;self.ult_stage07=0;self.ult_serial07=0;self.ult_tick07=0.;self.ult_suppress07=false;
    }
    pub(super) fn cancel_ultimate07(&mut self){
        // Room travel never carries a rotating strike or a blink across a
        // portal. Already earned (unused) charge remains the player's.
        self.ult_left07=0.;self.ult_total07=0.;self.ult_stage07=0;self.ult_tick07=0.;self.ult_suppress07=false;
    }
    pub(super) fn ultimate_active07(&self)->bool{self.ult_left07>0.0001}
    pub(super) fn record_ultimate_damage07(&mut self,dealt:f32,killed:bool,boss:bool){
        // Invoked at the actual enemy HP transition, not on input, visuals,
        // spawned shots, destructible crates, or damage exceeding remaining HP.
        if self.dead||self.win||self.unlocked||!self.combat_room07()||self.ultimate_active07()||self.ult_suppress07||
           !dealt.is_finite()||dealt<=0.{return;}
        let hit=dealt*(if boss{0.30}else{0.62});
        let kill=if killed{if boss{16.0}else{6.0}}else{0.};
        self.ult_charge07=(self.ult_charge07+hit+kill).clamp(0.,MAX_ULT07);
    }
    fn ult_dir07(input:Vector2)->Vector2{
        if input.x.is_finite()&&input.y.is_finite()&&input.length()>0.01{input.normalized_or_zero()}else{Vector2::RIGHT}
    }
    pub(super) fn activate_ultimate07(&mut self,aim:Vector2)->bool{
        if self.dead||self.win||self.unlocked||self.corridor_dir>=0||!self.combat_room07()||
           self.ultimate_active07()||self.ult_charge07<MAX_ULT07-0.00001||
           !self.enemies.iter().any(|e|e.hp>0.){return false;}
        self.cancel_melee128(false);self.ult_charge07=0.;self.ult_stage07=0;self.ult_tick07=0.;self.ult_serial07=self.ult_serial07.wrapping_add(1);
        self.ult_aim07=Self::ult_dir07(aim);self.ult_origin07=self.p;
        self.ult_total07=match self.hero{0=>2.10,1=>1.75,2=>2.65,3=>1.25,_=>1.55};
        self.ult_left07=self.ult_total07;
        self.charge04=0.; // a charge-weapon cannot queue a star during an ultimate
        self.skill_fx=self.skill_fx.max(0.18);
        let at=self.p;
        match self.hero{
            0=>{self.fx03(at,at,18,0.22,52.);},
            1=>{self.fx03(at,at+self.ult_aim07*24.,19,0.20,0.);},
            2=>{self.fx03(at,at,20,0.26,30.);},
            3=>{self.armor=3.;self.inv=self.inv.max(0.74);self.fx03(at,at,21,0.50,43.);},
            _=>{self.dash_time=0.;self.inv=self.inv.max(0.16);self.fx03(at,at,22,0.20,0.);}
        }
        true
    }
    pub(super) fn ultimate_data07(&self)->PackedFloat32Array{
        let active=self.ultimate_active07();
        let progress=if self.ult_total07>0.{(self.ult_tick07/self.ult_total07).clamp(0.,1.)}else{0.};
        PackedFloat32Array::from(&[self.ult_charge07,MAX_ULT07,self.ult_left07.max(0.),self.ult_total07,self.hero as f32,
            if active{1.}else{0.},progress,self.ult_aim07.x,self.ult_aim07.y,self.ult_stage07 as f32,self.ult_serial07 as f32,
            self.ult_origin07.x,self.ult_origin07.y][..])
    }
    fn ult_area07(&mut self,at:Vector2,range:f32,damage:f32,crit:bool,frost:f32,id:i32){
        let obs=Self::obstacles(self.shape());let boss=self.boss_radius04()-6.;
        for i in 0..self.enemies.len(){
            let e=self.enemies[i];if e.hp<=0.{continue;}
            if e.p.distance_to(at)<=range+if e.boss{boss}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)-6.}else{0.}&&Self::clear_segment03(at,e.p,&obs){
                self.damage_enemy03(i,damage,crit,frost,id,at);
            }
        }
    }
    // A real cut through hostile projectiles within the actual clear radius.
    // The effect cannot clear shots hidden behind solid obstacles.
    fn ult_cut_shots07(&mut self,at:Vector2,range:f32,kind:i32){
        let obs=Self::obstacles(self.shape());let mut cuts=Vec::with_capacity(24);
        for b in &mut self.bullets{
            if b.hostile&&b.life>0.&&b.p.distance_to(at)<=range&&Self::clear_segment03(at,b.p,&obs){
                cuts.push(b.p);b.life=0.;
            }
        }
        let count=cuts.len();for pos in cuts.into_iter().take(24){self.fx03(at,pos,kind,0.17,0.8);}
        if count>0{self.reflect_fx=self.reflect_fx.max(0.17);}
    }
    fn steer_sera07(&mut self,input:Vector2,d:f32){
        if !input.x.is_finite()||!input.y.is_finite()||input.length()<0.01{return;}
        let to=input.normalized_or_zero();let from=Self::ult_dir07(self.ult_aim07);
        let cross=from.x*to.y-from.y*to.x;let dot=from.dot(to).clamp(-1.,1.);
        let turn=cross.atan2(dot).clamp(-d*11.,d*11.);
        self.ult_aim07=from.rotated(turn).normalized_or_zero();
    }
    fn ult_shot07(&mut self,dir:Vector2,stage:u8,scale:f32){
        if self.bullets.len()>=1000{return;}
        let side=Vector2::new(-dir.y,dir.x);let off=if stage%2==0{3.4}else{-3.4};
        let candidate=self.p+dir*11.+side*off;
        let obs=Self::obstacles(self.shape());
        let p=if self.valid(candidate,1.)&&Self::clear_segment03(self.p,candidate,&obs){candidate}else{self.p};
        // Actual aimed, critical piercing bullets. variant70 is explicitly
        // excluded from recharging the ultimate even if one survives its end.
        self.bullets.push(Bullet{p,v:dir*530.,life:0.94,damage:2.55*scale,hostile:false,k:2,
            pierce:2,bounces:0,crit:true,last_target:0,hit_lock:0.,chain:0,frost:0.,reflected:false,reflect_art1210:-1,hits:[0;12],hit_count:0,variant:70,motion112:ShotMotion112::default()});
        self.fx03(self.p,p+dir*42.,19,0.16,stage as f32);
    }
    fn ult_stasis07(&mut self,at:Vector2,stage:u8,scale:f32){
        let reach=[47.,76.,94.,108.,114.,114.][stage.min(5)as usize];
        self.fx03(at,at,20,0.62,reach);
        self.ult_area07(at,reach,if stage==0{5.0*scale}else{2.6*scale},false,1.34,8);
        let obs=Self::obstacles(self.shape());
        // Each hostile projectile loses speed at most once to the field.
        // Subsequent pulses enlarge the stasis or catch newly spawned shots,
        // rather than multiplying velocity down to permanent immobility.
        for b in &mut self.bullets{
            if b.hostile&&b.life>0.&&b.variant!=71&&b.p.distance_to(at)<=reach&&Self::clear_segment03(at,b.p,&obs){
                b.v*=0.34;b.life=b.life.min(2.35);b.variant=71;
            }
        }
    }
    fn safe_blink07(&self,start:Vector2,target:Vector2,limit:f32)->Vector2{
        let delta=target-start;let dist=delta.length();if dist<0.01||!dist.is_finite(){return start;}
        let delta=delta.normalized_or_zero()*dist.min(limit);
        let n=(delta.length()/3.5).ceil().max(1.) as usize;
        let mut last=start;
        // A 6px player-sized swept path stays inside the same room and any
        // obstacle. Never cross a door or end beyond one solid cell.
        for k in 1..=n{
            let q=start+delta*(k as f32/n as f32);
            if q.x<53.||q.x>587.||q.y<80.||q.y>303.||!self.valid(q,6.0){break;}
            last=q;
        }
        last
    }
    fn ult_blink07(&mut self,stage:u8,scale:f32){
        let start=self.p;let aim=self.ult_aim07;let obs=Self::obstacles(self.shape());let body=self.boss_radius04();
        let mut best=None;let mut best_score=f32::MAX;
        for e in &self.enemies{
            if e.hp<=0.{continue;}
            let delta=e.p-start;let length=delta.length();if length>172.||length<0.01{continue;}
            let dir=delta.normalized_or_zero();let side=Vector2::new(-dir.y,dir.x);
            let stand=if e.boss{body+7.}else if miniboss_kind1214(e.k){miniboss_radius1214(e.k)+9.}else{17.5};let flank=side*(if stage%2==0{9.5}else{-9.5});
            let desired=e.p-dir*stand+flank;let end=self.safe_blink07(start,desired,115.);
            let touch=if e.boss{43.+body-6.}else if miniboss_kind1214(e.k){43.+miniboss_radius1214(e.k)-6.}else{43.};
            if end.distance_to(e.p)>touch||!Self::clear_segment03(end,e.p,&obs){continue;}
            let score=length*(1.-0.18*dir.dot(aim));
            if score<best_score{best_score=score;best=Some(end);}
        }
        let end=best.unwrap_or_else(||self.safe_blink07(start,start+aim*40.,40.));
        self.ult_origin07=start;
        if self.valid(end,6.){self.p=end;}
        self.dash_time=0.;self.inv=self.inv.max(0.30);
        self.fx03(start,self.p,22,0.27,stage as f32+1.);
        self.fx03(self.p,self.p,22,0.21,43.);
        let final_hit=stage==3;
        self.ult_area07(self.p,43.,(if final_hit{9.0}else{7.1})*scale,final_hit,0.18,4);
    }
    pub(super) fn ultimate_tick07(&mut self,d:f32,input:Vector2){
        if !self.ultimate_active07(){return;}
        if self.dead||self.win||self.corridor_dir>=0||!self.combat_room07(){self.cancel_ultimate07();return;}
        // The animation and actions finish on the same authoritative clock;
        // all timing marks are fired once even across a larger valid delta.
        let d=d.clamp(0.,0.035);
        if self.hero==1 {self.steer_sera07(input,d);}
        self.ult_tick07=(self.ult_tick07+d).min(self.ult_total07);
        self.ult_left07=(self.ult_total07-self.ult_tick07).max(0.);
        let times=match self.hero{0=>TIME_KAIN07,1=>TIME_SERA07,2=>TIME_VEYL07,3=>TIME_BRAN07,_=>TIME_REN07};
        let scale=1.+self.difficulty117()*0.075;
        // Damage generated by the ultimate, including the last pulse when
        // its timer is zero, can never immediately fund another ultimate.
        let prior=self.ult_suppress07;self.ult_suppress07=true;
        while (self.ult_stage07 as usize)<times.len()&&self.ult_tick07+0.00001>=times[self.ult_stage07 as usize]{
            let stage=self.ult_stage07;self.ult_stage07+=1;
            let at=self.p;if self.hero!=4{self.ult_origin07=at;}
            match self.hero{
                0=>{
                    self.fx03(at,at,18,0.36,70.);
                    self.inv=self.inv.max(0.13);
                    self.ult_area07(at,70.,4.6*scale,false,0.,0);
                    self.ult_cut_shots07(at,70.,18);
                },
                1=>{self.ult_shot07(self.ult_aim07,stage,scale);},
                2=>{self.ult_stasis07(at,stage,scale);},
                3=>{
                    self.armor=3.;self.inv=self.inv.max(0.50);
                    self.fx03(at,at,21,0.65,102.);
                    self.ult_area07(at,102.,18.5*scale,false,1.65,3);
                    self.ult_cut_shots07(at,102.,21);
                },
                _=>{self.ult_blink07(stage,scale);}
            }
        }
        self.ult_suppress07=prior;
    }
}
