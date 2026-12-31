// Included by combat04.rs to reuse the exact weapon specs/grades. Magazine
// ABI is unchanged: state[30] and combat_data[2] still mean loaded rounds
// and capacity, respectively. All new quantities are independent read-only
// ammo_data() for UI, not hidden fake charges.
impl VaultCore{
    fn ammo_mode110(&self,s:usize)->i32{
        // Unlimited reserve travels with the actual starter/Rush item,
        // never with a particular hand. Loot weapons remain finite in slot0.
        self.weapon_snapshot124(s).mode()
    }
    fn reset_ammo_slot110(&mut self,s:usize){
        // Only used for a fresh run or dedicated single-weapon Rush equip.
        if self.weapon[s]<0||self.spec03(self.weapon[s],self.rarity[s]).mag<=0{
            self.reserve110[s]=-2;self.reserve_cap110[s]=-2;
        }else if crate::weapon_swap124::mana_mag125(self.weapon[s]){
            self.reserve110[s]=crate::weapon_swap124::MANA_MAG125;self.reserve_cap110[s]=crate::weapon_swap124::MANA_MAG125;
        }else if self.rush08.active()||s==0{
            self.reserve110[s]=-1;self.reserve_cap110[s]=-1;
        }else{
            let w=self.fresh_weapon124(self.weapon[s],self.rarity[s]);
            self.reserve110[s]=w.reserve;self.reserve_cap110[s]=w.cap;
        }
    }
    fn reset_resources110(&mut self){
        self.reset_ammo_slot110(0);self.reset_ammo_slot110(1);
        self.room_hit110=false;self.flawless_rooms110=0;self.flawless_boss_mask110=0;
        self.flawless_last110=0;self.flawless_serial110=0;
        self.clear_roles110();
    }
    pub(super) fn begin_resource_room110(&mut self){
        // Ammo and completed clear marks persist between rooms. Only genuine
        // new combat starts reset the local hit and specialist state. No
        // return/teleport can re-award a room, since its cleared flag is native.
        self.boss_supply118=BossSupply118::default();self.room_hit110=false;self.clear_roles110();
    }
    fn reload_has_reserve110(&self)->bool{
        match self.ammo_mode110(self.slot){
            3=>self.reserve110[self.slot]>0,
            4=>{let s=self.active_spec03();crate::weapon_swap124::mana_charge_capacity125(self.energy,s.cost,s.mag)>self.mag[self.slot]},
            _=>true,
        }
    }
    fn finish_reload110(&mut self){
        let s=self.slot;let cap=self.active_spec03().mag;
        if cap<=0{return;}
        let need=(cap-self.mag[s]).max(0);
        if self.ammo_mode110(s)==3{
            let take=need.min(self.reserve110[s].max(0));
            self.mag[s]+=take;self.reserve110[s]-=take;
        }else if self.ammo_mode110(s)==4{
            // Recharge only as many charges as current mana can actually pay
            // for. Mana is spent once, at the existing accepted-shot gate.
            // Partial recharge never destroys previously loaded charges.
            let spec=self.active_spec03();
            let affordable=crate::weapon_swap124::mana_charge_capacity125(self.energy,spec.cost,cap);
            self.mag[s]=self.mag[s].max(affordable).min(cap);
        }else{self.mag[s]=cap;}
    }
    fn ammo_target124(&self)->Option<usize>{crate::weapon_swap124::finite_ammo_slot124(self.held_weapons124(),self.slot)}
    pub(super) fn can_ammo110(&self)->bool{self.ammo_target124().is_some()}
    pub(super) fn restore_ammo110(&mut self,mags:i32)->bool{
        let Some(s)=self.ammo_target124()else{return false;};
        if mags<=0{return false;}
        let before=self.weapon_snapshot124(s);
        let after=crate::weapon_swap124::refill124(before,mags,self.spec03(before.id,before.rank).mag);
        self.reserve110[s]=after.reserve;
        after.reserve>before.reserve
    }
    fn room_resource_pressure110(&self)->bool{
        !self.rush08.active()&&self.rooms[self.room].is_some_and(|r|matches!(r.kind,1|8|9|10))
    }
    fn ammo_drop110(&mut self,p:Vector2){
        if !self.room_resource_pressure110(){return;}
        let Some(s)=self.ammo_target124()else{return;};
        let mag=self.spec03(self.weapon[s],self.rarity[s]).mag;
        let low=self.reserve110[s]<mag*2;
        if self.rng.range(if low{4}else{9})==0{
            self.push_drop129(p+Vector2::new(0.,-7.),5);
        }
    }
    pub(super) fn ammo_data110_impl(&self)->PackedInt32Array{
        let mut v=[0;10];
        for s in 0..2{
            let i=s*5;let mode=self.ammo_mode110(s);
            let cap=if mode==0{0}else{self.spec03(self.weapon[s],self.rarity[s]).mag};
            v[i]=if mode==0{0}else{self.mag[s].max(0)};v[i+1]=cap;
            v[i+2]=match mode{2=>-1,3=>self.reserve110[s].max(0),4=>crate::weapon_swap124::MANA_MAG125,_=>-2};
            v[i+3]=match mode{2=>-1,3=>self.reserve_cap110[s].max(0),4=>crate::weapon_swap124::MANA_MAG125,_=>-2};
            v[i+4]=mode;
        }
        PackedInt32Array::from(&v[..])
    }
    // Actual accepted damage, including a lost shield/armor pip, spoils the
    // perfect room. A native clear calls this exactly once after every wave,
    // before entering another room, and only while player is alive.
    pub(super) fn flawless_clear110(&mut self){
        if self.dead||self.room_hit110{return;}
        let kind=self.rooms[self.room].map(|r|r.kind).unwrap_or(-1);
        // A paid mimic reopens a previously cleared ordinary room. It must not grant the one-time flawless room reward again.
        if kind==1&&self.chest_lock_data110().as_slice().get(4).copied()==Some(1.){return;}
        if !self.rush08.active()&&kind==1{
            self.flawless_rooms110=self.flawless_rooms110.saturating_add(1);
            // One small practical reward. No automatic permanent upgrades.
            if !self.restore_ammo110(1){self.coins+=1;}
            if self.has_relic110(15)&&self.armor<3.{self.armor=(self.armor+1.).min(3.);self.build110.effect(15);}
            self.flawless_last110=1;
        }else if kind==4{
            let b=self.order[self.floor as usize].clamp(0,9)as u32;
            let bit=1u32<<b;
            if self.flawless_boss_mask110&bit!=0{return;}
            self.flawless_boss_mask110|=bit;
            if !self.rush08.active()&&!self.restore_ammo110(1){self.coins+=2;}
            // The UI's encyclopedia can retain this discovered guardian mark
            // across runs, without adding health/damage or breaking Rush.
            self.flawless_last110=2;
        }else{return;}
        self.flawless_serial110=self.flawless_serial110.wrapping_add(1).max(1);
    }
    pub(super) fn flawless_data110_impl(&self)->PackedInt32Array{
        PackedInt32Array::from(&[self.room_hit110 as i32,self.flawless_rooms110,
            self.flawless_boss_mask110 as i32,self.flawless_last110,
            (self.flawless_serial110&0x7fff_ffff)as i32][..])
    }
}
