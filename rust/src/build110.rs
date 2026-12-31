use super::*;
// 0.11 original mechanics. This state is run-local except the validated unlock
// bitmask supplied by the persistent meta controller before a new run.
#[derive(Clone,Copy)]
pub(super) struct Poison110{pub z:u32,pub remaining:f32,pub tick:f32,pub origin:Vector2}
pub(super) struct Build110 {
    pub unlocks:u32,
    pub mirror_charges:u8,pub mirror_left:f32,pub spark_left:f32,
    pub frost_cd:f32,pub roll_shot:f32,pub roll_crit:f32,pub swap_left:f32,pub swap_target:i32,pub last_direct_weapon:i32,pub last_direct_left:f32,pub combo_hits:u32,pub normal_melee:bool,
    pub poison:Vec<Poison110>,pub processing:bool,pub proc_serial:u32,pub proc_id:i32,
}
impl Default for Build110{
    fn default()->Self{Self{unlocks:0,
        mirror_charges:0,mirror_left:0.,spark_left:0.,frost_cd:0.,roll_shot:0.,roll_crit:0.,swap_left:0.,
        swap_target:-1,last_direct_weapon:-1,last_direct_left:0.,combo_hits:0,normal_melee:false,poison:Vec::new(),processing:false,proc_serial:0,proc_id:-1}}
}
impl Build110{
    pub fn reset(&mut self){let unlocks=self.unlocks;*self=Self{unlocks,..Self::default()};}
    pub fn room(&mut self){self.poison.clear();self.processing=false;self.normal_melee=false;}
    pub fn tick(&mut self,d:f32){
        for v in [&mut self.mirror_left,&mut self.spark_left,&mut self.frost_cd,&mut self.roll_shot,&mut self.roll_crit,&mut self.swap_left,&mut self.last_direct_left]{*v=(*v-d).max(0.);}
        if self.mirror_left<=0.{self.mirror_charges=0;}
    }
    pub fn effect(&mut self,id:i32){self.proc_serial=self.proc_serial.wrapping_add(1).max(1);self.proc_id=id;}
}
impl VaultCore{
    pub(super) fn weapon_allowed110(&self,id:i32)->bool{
        crate::melee126::weapon_allowed126(id,self.build110.unlocks)
    }
    pub(super) fn relic_allowed110(&self,id:i32)->bool{
        (0..=9).contains(&id)||((10..=17).contains(&id)&&self.build110.unlocks&(1<<(id-6))!=0)
    }
    pub(super) fn weapon_pool110(&self,base:i32)->Vec<i32>{
        crate::melee126::campaign_pool126(base,self.build110.unlocks)
    }
    pub(super) fn pick_weapon110(&mut self,base:i32)->i32{
        let pool=self.weapon_pool110(base);let total=crate::weapon129::weight_sum129(&pool);pool[crate::weapon129::weighted_index129(&pool,self.rng.range(total)as u64)]
    }
    pub(super) fn has_relic110(&self,id:i32)->bool{(0..18).contains(&id)&&self.relic&(1u32<<id)!=0}
    pub(super) fn roll_end110(&mut self){self.build110.roll_shot=0.8;if self.has_relic110(13){self.build110.roll_crit=0.9;}}
    pub(super) fn switched110(&mut self,before:i32,after:i32){
        let melee=crate::melee126::is_melee126;
        if self.has_relic110(17)&&before>=0&&after>=0&&melee(before)!=melee(after)&&self.build110.last_direct_left>0.&&self.build110.last_direct_weapon==before{self.build110.swap_left=1.5;self.build110.swap_target=after;}else{self.build110.swap_left=0.;self.build110.swap_target=-1;}
    }
    pub(super) fn synergy_packet110(&self)->PackedFloat32Array{
        PackedFloat32Array::from(&[self.build110.proc_serial as f32,self.build110.proc_id as f32,self.build110.mirror_charges as f32,self.build110.roll_shot,self.build110.roll_crit,self.build110.swap_left,self.build110.poison.len() as f32][..])
    }
    pub(super) fn mark_poison110(&mut self,idx:usize,origin:Vector2){
        if idx>=self.enemies.len()||self.enemies[idx].hp<=0.{return;}
        let z=self.enemies[idx].z;
        if let Some(p)=self.build110.poison.iter_mut().find(|p|p.z==z){p.remaining=2.4;p.origin=origin;return;}
        if self.build110.poison.len()<64{self.build110.poison.push(Poison110{z,remaining:2.4,tick:0.4,origin});}
    }
    pub(super) fn poison_take110(&mut self,z:u32)->bool{
        if let Some(i)=self.build110.poison.iter().position(|p|p.z==z){self.build110.poison.swap_remove(i);true}else{false}
    }
}
