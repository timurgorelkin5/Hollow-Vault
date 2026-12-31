// Secondary volleys share the actor lifetime. Angles lock before the
// warning is published. Bullets remain ordinary native collision objects.
impl VaultCore {
    fn queue_follow114(&self,e:&mut Enemy,code:i32) {
        if self.unlocked || e.motion>0. || self.dead || e.hp<=0. {return;}
        let dist=e.p.distance_to(self.p);
        if e.boss {
            if code>=FIRST_PHRASE112 || self.music_blocks_boss113() {return;}
            let (hazards,shots,safe)=self.boss_pressure110(*e);
            if hazards>=4 || shots>=19 || safe<3 || dist<74. {return;}
            // One clear punish interval after each short string.
            if e.serial % (if e.phase==0 {3} else {4}) == 0 {return;}
            e.follow_count=if e.phase>0 && shots<10 && hazards<=1 {2} else {1};
            e.follow_time=if e.phase>0 {0.37} else {0.46};
            e.cool=e.cool.max(e.follow_time+0.29+0.34*(e.follow_count-1) as f32);
        } else {
            if !self.room_scope112() || e.phase!=0 || dist<78. || dist>285. {return;}
            let role=self.role_for112(e.k,0);
            if role==ROLE_PRESS112 || (e.z+e.serial)%3==0 {return;}
            if self.enemies.iter().any(|a|a.z!=e.z&&a.follow_count>0) ||
               self.bullets.iter().filter(|b|b.hostile).count()>14 {return;}
            if !Self::clear_segment03(e.p,self.p,&Self::obstacles(self.shape())) {return;}
            e.follow_count=1;e.follow_time=if role==ROLE_MARK112 {0.43}else{0.51};
            e.cool=e.cool.max(0.82);
        }
        let lead=if e.boss {0.27}else{0.19};
        e.follow_dir=e.p.direction_to(self.p+self.walk114*lead);
        e.follow_total=e.follow_time;
    }
    fn rays114(&self,e:Enemy)->Vec<(Vector2,f32,i32)> {
        let mut rays=Vec::with_capacity(24);
        if e.follow_count==0 || e.hp<=0. {return rays;}
        let side=if (e.z+e.serial)%2==0 {1.}else{-1.};
        let late=e.phase>0;
        let flip=if e.follow_count==2 {-side} else {side};
        let speed=if e.boss {128.+self.level03()*4.}else{125.+self.level03()*3.};
        let mut ray=|angle:f32,mul:f32,variant:i32|{
            rays.push((e.follow_dir.rotated(angle),speed*mul,variant));
        };
        if !e.boss {
            match self.role_for112(e.k,e.phase){
                ROLE_MARK112=>{ray(0.,1.16,1);if self.floor>=3 {ray(0.28*side,0.92,0);}},
                _=>{ray(-0.15,0.95,2);ray(0.15,0.95,2);}
            }
            return rays;
        }
        // Each guardian has a distinct follow-up and a second-phase answer.
        match self.biome03() {
            0=>{for i in -3..=3 {if i!=flip as i32 {ray(i as f32*0.215,if i==0{1.14}else{0.94},0);}}}
            1=>{for i in 0..14 {if i!=1&&i!=13 {ray(i as f32*TAU03/14.+0.17*flip,0.69+(i%2) as f32*0.24,2);}}}
            2=>{for i in -2..=2 {let a=i as f32*0.33+0.09*flip;ray(a,1.22,1);ray(a,0.73,2);}}
            3=>{for arm in 0..4 {for j in 0..3 {ray(arm as f32*TAU03/4.+flip*j as f32*0.15,1.1-j as f32*0.11,3);}}}
            4=>{for j in -5..=5 {if (j-flip as i32*2).abs()>1 {ray(j as f32*0.175,1.16-0.058*(j as f32).abs(),2);}}}
            5=>{for j in 0..4 {let a=flip*(j as f32*0.18-0.11);ray(a,1.36-0.11*j as f32,1);ray(a+3.14159,0.85,3);}}
            6=>{for i in 0..6 {let a=i as f32*TAU03/6.+0.19*flip;ray(a,0.79,3);ray(a+0.14*flip,1.12,0);}}
            7=>{for i in -2..=2 {let a=i as f32*0.48;ray(a,1.,1);ray(a+flip*0.13,0.72,2);}}
            8=>{for i in 0..17 {if i%5!=2 {ray(i as f32*TAU03/17.+flip*0.08,0.61+(i%3) as f32*0.18,2);}}}
            _=>{for arm in 0..5 {for i in 0..3 {ray(arm as f32*TAU03/5.+flip*(0.11*i as f32+if late{0.14}else{0.}),0.74+0.17*i as f32,3);}}}
        }
        rays
    }
    fn tick_follow114(&mut self,e:&mut Enemy,d:f32) {
        if e.follow_count==0{return;}
        if self.unlocked || self.dead || self.win || (e.boss&&self.music_blocks_boss113()) {e.follow_count=0;return;}
        e.follow_time-=d;
        if e.follow_time>0.{return;}
        let limit=if e.boss{48}else{23};
        let mut count=self.bullets.iter().filter(|b|b.hostile&&b.life>0.).count();
        let mut fired=false;
        if !e.boss || self.boss_pressure110(*e).2>=2 {
            for (dir,speed,variant) in self.rays114(*e) {
                if count>=limit {break;}
                let reach=if e.boss{(self.boss_radius04()*0.66).clamp(18.,45.)}else{9.};
                let start=self.cap_end03(e.p,dir,reach,2.);
                if start.distance_to(self.p)<44. || start.distance_to(e.p)<reach-1. || !self.valid(start,2.){continue;}
                let prev=self.bullets.len();
                self.emit03(*e,dir,speed,if e.boss {0.90}else{0.8},variant);
                if self.bullets.len()>prev {self.bullets[prev].life=3.1;count+=1;fired=true;}
            }
        }
        if fired {self.volley114=self.volley114.wrapping_add(1);self.volley_kind114=if e.boss{10+self.biome03()}else{e.k};}
        e.follow_count-=1;
        if e.follow_count>0 {
            e.follow_time=0.36;e.follow_total=0.36;
            e.follow_dir=e.p.direction_to(self.p);
        }
    }
    pub(super) fn intentions114(&self)->PackedFloat32Array {
        let mut a=vec![self.volley114 as f32,self.volley_kind114 as f32,self.guard114,self.blocks114 as f32];
        for e in &self.enemies {
            if e.follow_count==0 || e.hp<=0. {continue;}
            for (dir,_,_) in self.rays114(*e){
                let reach=if e.boss{(self.boss_radius04()*0.66).clamp(18.,45.)}else{9.};
                let start=self.cap_end03(e.p,dir,reach,2.);
                if start.distance_to(e.p)<reach-1. {continue;}
                let end=self.cap_end03(start,dir,if e.boss {58.}else{82.},2.);
                a.extend([start.x,start.y,end.x,end.y,1.-e.follow_time/e.follow_total.max(0.01),if e.boss{1.}else{0.}]);
            }
        }
        PackedFloat32Array::from(a.as_slice())
    }
}
