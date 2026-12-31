//! Close-range pickup attraction; independent of graphics and Godot types.
#[derive(Clone,Copy,Debug,Default)]
pub(super) struct Magnet123{left:f32,speed:f32,travel:f32}
impl Magnet123{
    pub(super) fn radius(relic:bool)->f32{if relic{82.}else{54.}}
    pub(super) fn leash(relic:bool)->f32{if relic{108.}else{64.}}
    pub(super) fn reset(&mut self){*self=Self::default();}
    // A close pass starts a brief latch. The latch may outlast the trigger
    // radius just enough to catch a running hero, but never chases the room.
    // Time-accurate acceleration integration, including terminal velocity.
    pub(super) fn advance(&mut self,distance:f32,near_pass:bool,clear:bool,d:f32,relic:bool)->f32{
        if !clear||!distance.is_finite()||distance>Self::leash(relic){self.reset();return 0.;}
        let d=d.clamp(0.,0.035);
        let(base,accel,cap,lifetime,budget)=if relic{(132.,1430.,390.,0.46,132.)}else{(108.,1240.,345.,0.38,82.)};
        if near_pass{
            if self.left<=0.{self.speed=base;self.travel=0.;}
            self.left=lifetime;
        }
        if self.left<=0.||self.travel>=budget{self.reset();return 0.;}
        let dt=d.min(self.left);self.left=(self.left-dt).max(0.);
        let accelerate=dt.min(((cap-self.speed)/accel).max(0.));
        let next=(self.speed+accel*accelerate).min(cap);
        let delta=((self.speed+next)*0.5*accelerate+cap*(dt-accelerate)).min(distance).min(budget-self.travel);
        self.speed=next;self.travel+=delta;
        delta.max(0.)
    }
}
pub(super) fn closest_pass123(a:[f32;2],b:[f32;2],p:[f32;2])->[f32;2]{
    let v=[b[0]-a[0],b[1]-a[1]];
    let q=((p[0]-a[0])*v[0]+(p[1]-a[1])*v[1])/(v[0]*v[0]+v[1]*v[1]).max(0.00001);
    let t=q.clamp(0.,1.);[a[0]+v[0]*t,a[1]+v[1]*t]
}
// Exact continuous segment/AABB slab intersection (expanded pickup radius).
// Handles slender pillars and endpoints, unlike point sampling.
pub(super) fn blocked_rect123(a:[f32;2],b:[f32;2],rect:(f32,f32,f32,f32),pad:f32)->bool{
    let (x,y,w,h)=rect;let lo=[x-pad,y-pad];let hi=[x+w+pad,y+h+pad];
    let mut t0=0.0_f32;let mut t1=1.0_f32;
    for axis in 0..2{
        let d=b[axis]-a[axis];
        if d.abs()<0.000001{if a[axis]<lo[axis]||a[axis]>hi[axis]{return false;}}
        else{
            let u=(lo[axis]-a[axis])/d;let v=(hi[axis]-a[axis])/d;
            t0=t0.max(u.min(v));t1=t1.min(u.max(v));if t0>t1{return false;}
        }
    }
    true
}


