//! Continuous sprite-aligned hurt zones. Ray/segment intersection does
//! not depend on cursor location, enemy lock-on or endpoint-only tests.
pub(super) fn ellipse_t(a:[f32;2],b:[f32;2],center:[f32;2],r:[f32;2])->Option<f32>{
    if r[0]<=0.||r[1]<=0.{return None;}
    let x=(a[0]-center[0])/r[0];let y=(a[1]-center[1])/r[1];
    let dx=(b[0]-a[0])/r[0];let dy=(b[1]-a[1])/r[1];
    let c=x*x+y*y-1.;if c<=0.{return Some(0.);}
    let aa=dx*dx+dy*dy;if aa<1e-12{return None;}
    let bb=x*dx+y*dy;let disc=bb*bb-aa*c;
    if disc<0.{return None;}
    let t=(-bb-disc.sqrt())/aa;
    (t>=0.&&t<=1.).then_some(t)
}
pub(super) fn rect_t(a:[f32;2],b:[f32;2],mn:[f32;2],mx:[f32;2])->Option<f32>{
    let mut lo:f32=0.;let mut hi:f32=1.;
    for i in 0..2{
        let d=b[i]-a[i];if d.abs()<1e-6{
            if a[i]<mn[i]||a[i]>mx[i]{return None;}
        }else{
            let u=(mn[i]-a[i])/d;let v=(mx[i]-a[i])/d;
            lo=lo.max(u.min(v));hi=hi.min(u.max(v));if lo>hi{return None;}
        }
    }
    (lo>=0.&&lo<=1.).then_some(lo)
}
/// Relative center offsets + ellipse radii in logical pixels, calibrated
/// against native sprite extents and anchor (ordinary enemies use foot pivot).
/// Stable core hit zones avoid invisible corners of rectangular alpha padding.
pub(super) fn zones(b:i32,k:i32,boss:bool,phase:i32)->([[f32;4];3],usize){
    if !boss&&crate::miniboss_kind1214(k){
        let r=crate::miniboss_radius1214(k);
        return ([[0.,0.,r+1.,r+1.],[0.,-15.,r+7.,20.],[0.;4]],2)
    }
    if !boss{
        const BODY:[[(f32,f32,f32);3];6]=[
            [(13.5,16.5,-11.),(13.5,15.,-10.),(12.,16.5,-11.)],
            [(11.5,16.5,-11.),(12.,15.5,-10.),(13.,16.5,-11.)],
            [(14.,16.5,-11.),(14.,16.5,-11.),(15.,16.5,-11.5)],
            [(10.,10.5,-5.),(14.5,9.5,-4.),(10.5,16.,-11.)],
            [(14.,11.,-6.),(13.,9.,-4.),(14.,11.5,-6.)],
            [(11.5,14.,-9.),(14.,15.5,-12.),(15.,15.,-10.)]
        ];
        let (rx,ry,y)=BODY[(b-4).clamp(0,5)as usize][k.clamp(0,2)as usize];
        return ([[0.,0.,11.4,11.4],[0.,y,rx,ry],[0.;4]],2)
    }
    // Dimensions derive from the approved pixel grid, excluding the sky
    // around wings, orbital satellites and transparent decorative padding.
    match (b,phase){
        (4,0)=>([[0.,-4.,67.,57.],[0.,-39.,36.,32.],[0.,38.,49.,33.]],3),
        (4,_)=>([[0.,-5.,70.,48.],[0.,-33.,38.,27.],[0.,28.,50.,28.]],3),
        (5,0)=>([[0.,0.,31.,46.],[0.,-20.,41.,20.],[0.,25.,28.,24.]],3),
        (5,_)=>([[0.,0.,45.,31.],[0.;4],[0.;4]],1),
        (6,0)=>([[0.,0.,72.,70.],[-39.,-25.,32.,33.],[37.,27.,31.,34.]],3),
        (6,_)=>([[0.,0.,86.,65.],[-49.,-20.,37.,36.],[47.,22.,37.,36.]],3),
        (7,0)=>([[0.,0.,34.,44.],[0.,-28.,31.,24.],[0.,28.,30.,22.]],3),
        (7,_)=>([[0.,0.,41.,44.],[0.,-27.,35.,23.],[0.,27.,35.,23.]],3),
        (8,0)=>([[0.,0.,85.,60.],[-35.,-29.,47.,42.],[35.,23.,47.,42.]],3),
        (8,_)=>([[0.,0.,84.,58.],[-42.,-20.,47.,38.],[42.,20.,47.,38.]],3),
        (9,0)=>([[0.,0.,92.,68.],[-49.,-25.,51.,40.],[49.,24.,51.,40.]],3),
        (9,_)=>([[0.,0.,93.,53.],[-49.,-20.,51.,34.],[49.,19.,51.,34.]],3),
        _=>([[0.,0.,26.,30.],[0.;4],[0.;4]],1)
    }
}
#[cfg(test)]
mod tests{
    use super::*;
    #[test]fn continuous_hit_graze_and_miss(){
        let a=[0.,0.];let b=[100.,0.];
        assert!((ellipse_t(a,b,[50.,0.],[8.,8.]).unwrap()-0.42).abs()<0.0001);
        assert!(ellipse_t(a,b,[50.,9.],[8.,8.]).is_none());
        assert!((ellipse_t(a,b,[50.,8.],[8.,8.]).unwrap()-0.5).abs()<0.0001);
        assert!(ellipse_t([55.,0.],[80.,0.],[50.,0.],[8.,8.]).is_some());
        assert!(ellipse_t(a,[40.,0.],[50.,0.],[8.,8.]).is_none());
    }
    #[test]fn visible_upper_body_not_ground_only(){
        for b in 4..=9{for k in 0..3{
            let (z,n)=zones(b,k,false,0);
            let center=[100.,100.+z[1][1]];
            let a=[0.,center[1]];let q=[200.,center[1]];
            assert!(n==2&&ellipse_t(a,q,center,[z[1][2],z[1][3]]).is_some());
        }}
    }
    #[test]fn blockers_have_ordered_intersections(){
        let a=[0.,0.];let b=[100.,0.];
        assert!(rect_t(a,b,[30.,-2.],[31.,2.]).unwrap()<ellipse_t(a,b,[60.,0.],[10.,10.]).unwrap());
        assert!(rect_t(a,b,[81.,-2.],[82.,2.]).unwrap()>ellipse_t(a,b,[60.,0.],[10.,10.]).unwrap());
        assert!(rect_t(a,b,[30.,5.],[31.,6.]).is_none());
    }
}
