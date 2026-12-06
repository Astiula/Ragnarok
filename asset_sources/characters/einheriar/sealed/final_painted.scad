$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
body_height = 1800;
waist_z = 1020;
shoulder_z = 1445;
hip_z = 935;
neck_base = 1483;
head_base = 1551;
shoulder_x = 191;
arm_splay = 25;
upper_arm_len = 318;
forearm_len = 245;
hip_x = 88;
leg_splay = 6;
thigh_len = 433;
calf_len = 379;
calf_splay = 2;
ankle_x = hip_x+thigh_len*sin(leg_splay)+calf_len*sin(calf_splay);
ankle_z = hip_z-thigh_len*cos(leg_splay)-calf_len*cos(calf_splay);
foot_yaw = 6;

// ===== modules =====
// ============================================================================
// lib/assembly.scad — production-level assembly-interface helpers
// ----------------------------------------------------------------------------
// Injected into the incremental build seed only in assembly-aware mode
// (--assembly / PROCEDURA_INCREMENTAL_ASSEMBLY). Gives the per-part generator a
// shared vocabulary of MATING FEATURES so two parts fit like a real product
// instead of merely overlapping.
//
// The one rule that makes generated parts actually assemble: every male/female
// pair is cut from ONE shared nominal dimension plus a signed FIT offset — never
// model the two halves from two independent literals. Read the neighbour's
// nominal from the SCAD-so-far buffer and reuse it here.
//
// Clearances are FDM-tuned (PROCEDURA_ASSEMBLY_PROCESS=fdm): larger than machined
// so parts don't weld solid or rattle when 3D-printed.
//
// CONVENTION
//   * MALE / additive solids  (asm_peg, asm_boss, asm_snap_tab, asm_tab)
//       -> union() them onto the part.
//   * FEMALE / negative tools  (asm_socket, asm_bolt_hole, asm_bolt_circle,
//       asm_snap_window, asm_slot)
//       -> subtract:  difference() { my_body(); asm_socket(...); }
//   * Every male tip and female mouth carries a LEAD-IN CHAMFER so the part
//     self-centres as it seats — the single cheapest thing that makes a
//     generated part assemble. Keep it; do not model bare cylinders.
//   * $fn is inherited from the build (set globally); do not override it here.
// ============================================================================

// NOTE: the fit/size FUNCTIONS live at the BOTTOM of this file, after the
// modules. OpenSCAD hoists all defs, so order is irrelevant — but keeping the
// first top-level definition a MODULE means that when this library is inlined
// into the build seed, the function bodies never land in the seed's "params"
// region (which is scanned as `name = value` globals), so nothing here is ever
// mistaken for a build parameter.

// ---- pin / peg ↔ socket ----------------------------------------------------
// MALE peg, base at origin, growing +Z, with a chamfered self-centring tip.
// Pair with asm_socket(d, ...) cut from the SAME d.
module asm_peg(d, len) {
    lead = asm_lead(d);
    union() {
        cylinder(h = max(0.01, len - lead), d = d);
        translate([0, 0, len - lead])
            cylinder(h = lead, d1 = d, d2 = max(0.2, d - 2 * lead));
    }
}

// FEMALE socket NEGATIVE tool. Bore = d + fit; mouth flares for lead-in.
// Drill downward into a body whose top face sits at z = depth.
module asm_socket(d, depth, cls = "location") {
    bore = d + 2 * asm_fit(cls);
    lead = asm_lead(bore);
    union() {
        translate([0, 0, -0.01]) cylinder(h = depth + 0.02, d = bore);
        translate([0, 0, depth - lead])
            cylinder(h = lead + 0.01, d1 = bore, d2 = bore + 2 * lead);
    }
}

// ---- fasteners -------------------------------------------------------------
// Single clearance-hole NEGATIVE tool for a metric screw, drilled downward from
// the z=0 top face to z=-depth, with a lead-in funnel and optional counterbore
// for a socket-head cap screw.
module asm_bolt_hole(m, depth, cbore = false, cbore_d = 0, cbore_depth = 0) {
    cd   = asm_bolt_clear_d(m);
    lead = 0.6;
    cbd  = cbore_d     > 0 ? cbore_d     : cd + m;   // head pocket
    cbh  = cbore_depth > 0 ? cbore_depth : m;
    union() {
        translate([0, 0, -depth]) cylinder(h = depth + 0.02, d = cd);
        // entry funnel (countersink lead-in) at the top face
        translate([0, 0, -lead]) cylinder(h = lead + 0.01, d1 = cd, d2 = cd + 2 * lead);
        if (cbore) translate([0, 0, -cbh]) cylinder(h = cbh + 0.02, d = cbd);
    }
}

// Bolt-circle pattern of clearance holes (NEGATIVE tool). `count` holes evenly
// on a circle of diameter `bcd`, rotated by `phase` degrees; drilled downward.
module asm_bolt_circle(bcd, count, m, depth, phase = 0, cbore = false) {
    for (i = [0 : max(1, count) - 1])
        rotate([0, 0, phase + i * 360 / max(1, count)])
            translate([bcd / 2, 0, 0])
                asm_bolt_hole(m, depth, cbore);
}

// MALE standoff / mounting boss (solid) with a screw bore differenced and a
// filleted base. Union onto a wall; screw drives into the bore from +Z.
module asm_boss(od, screw_d, height, cls = "press", fillet = 1) {
    difference() {
        union() {
            cylinder(h = height, d = od);
            cylinder(h = fillet, d1 = od + 2 * fillet, d2 = od);   // base fillet ring
        }
        translate([0, 0, -0.01])
            cylinder(h = height + 0.02, d = screw_d + 2 * asm_fit(cls));
    }
}

// ---- snap fit --------------------------------------------------------------
// MALE cantilever snap tab (solid). Beam of section thick(X) × width(Z=extrude)
// growing +Y (length); hook bump of `hook` faces +X near the tip, with a
// ramped lead-in so it deflects on insertion and latches behind the ledge.
module asm_snap_tab(width, length, thick, hook = 1.2) {
    linear_extrude(height = width)
        polygon([
            [0, 0],
            [thick, 0],
            [thick, length - 2 * hook],
            [thick + hook, length - hook],   // catch ledge
            [thick, length],                 // ramped tip (lead-in)
            [0, length],
        ]);
}

// FEMALE catch window (NEGATIVE tool) for a snap tab: a through pocket sized
// tab + `gap` all round so the hook clears on insertion and latches.
module asm_snap_window(width, length, thick, gap = 0.3) {
    translate([-gap, -gap, -gap])
        cube([thick + 2 * gap, length + 2 * gap, width + 2 * gap]);
}

// ---- tab / slot (planar keyed alignment) -----------------------------------
// MALE locating tab (solid): rectangular projection width(X) × thick(Y) growing
// +Z (length), with a chamfered tip that self-centres into a slot.
module asm_tab(width, thick, length, chamfer = 0.8) {
    ch = min(chamfer, min(width, thick) / 2 - 0.05);
    hull() {
        linear_extrude(height = 0.01) square([width, thick]);
        translate([ch, ch, length - 0.01])
            linear_extrude(height = 0.01) square([width - 2 * ch, thick - 2 * ch]);
    }
}

// FEMALE slot (NEGATIVE tool) sized tab + fit, with a funnel mouth at z=depth.
module asm_slot(width, thick, depth, cls = "location") {
    g    = asm_fit(cls);
    lead = 0.6;
    union() {
        translate([-g, -g, -0.01]) cube([width + 2 * g, thick + 2 * g, depth + 0.02]);
        translate([0, 0, depth - lead])
            hull() {
                translate([-g, -g, 0])
                    linear_extrude(height = 0.01) square([width + 2 * g, thick + 2 * g]);
                translate([-g - lead, -g - lead, lead])
                    linear_extrude(height = 0.01)
                        square([width + 2 * g + 2 * lead, thick + 2 * g + 2 * lead]);
            }
    }
}

// ---- fit / size functions (kept last; see NOTE at top) ---------------------
// Per-side offset in mm applied to the FEMALE feature (added to the shared
// nominal). Positive = clearance (gap); negative = interference (press).
//   clearance : free-moving slip fit (guides, shafts that must rotate/slide)
//   location  : snug hand-press register (locating pins/pegs, seams)
//   press     : interference (dowels, heat-set bushings — needs force/heat)
//   snap      : working gap for a flexing catch to clear then latch
function asm_fit(cls) =
    cls == "clearance" ? 0.25 :
    cls == "location"  ? 0.15 :
    cls == "press"     ? -0.05 :
    cls == "snap"      ? 0.20 :
    0.15;

// ISO-273-style clearance-hole diameter (normal series) for a metric screw M<m>.
function asm_bolt_clear_d(m) =
    m <= 2  ? m + 0.4 :
    m <= 3  ? m + 0.6 :
    m <= 6  ? m + 0.8 :
    m <= 12 ? m + 1.0 :
              m + 1.5;

// Lead-in chamfer size for a mouth / tip of diameter d (min 0.6 mm).
function asm_lead(d) = max(0.6, 0.15 * d);

module body_slice(xr, yr, z, y=0) {
    translate([0,y,z]) scale([xr,yr,1]) cylinder(r=1,h=2,$fs=0.1);
}

module torso() {
    sections = [[148,99,0,4],[153,102,36,3],[162,108,119,2],[180,116,232,0],[197,119,328,1],[202,106,390,5],[188,92,427,6],[110,74,463,7],[66,57,478,7]];
    color([0.2431,0.3216,0.3804]) {
        for(i=[0:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(side=[-1,1]) hull() {
            translate([side*139,-46,115]) scale([14,11,7]) sphere(1);
            translate([side*114,-76,102]) scale([22,9,6]) sphere(1);
            translate([side*79,-92,91]) scale([17,8,4]) sphere(1);
        }
    }
    color([0.1608,0.2314,0.2902]) {
        for(side=[-1,1]) hull() {
            translate([side*88,-37,451]) scale([16,8,8]) sphere(1);
            translate([side*47,-67,422]) scale([17,11,7]) sphere(1);
            translate([0,-84,399]) scale([18,13,6]) sphere(1);
        }
    }
}
module pelvis() {
    sections = [[148,91,-78,9],[175,108,-60,9],[177,111,-48,9],[173,112,-41,9],[166,112,18,8],[155,106,65,6],[162,108,76,5],[162,108,99,5],[155,102,107,5],[143,94,121,5]];
    color([0.2431,0.3216,0.3804]) {
        for(i=[0:5]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(s=[-1,1]) hull() {
            translate([s*125,-65,-46]) scale([10,12,8]) sphere(1);
            translate([s*97,-83,9]) scale([9,13,9]) sphere(1);
            translate([s*79,-91,49]) scale([8,10,7]) sphere(1);
        }
    }
    color([0.2118,0.1451,0.1137]) {
        for(i=[6:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
    }
    color([0.3922,0.4235,0.4431]) hull() {
        translate([-20,-100,85]) scale([9,8,13]) sphere(1);
        translate([20,-100,85]) scale([9,8,13]) sphere(1);
    }
}
module neck()
{
    color([0.6784, 0.4745, 0.3725])
        neck__paint_geom() children();
}

module neck__paint_geom() {
    union() {
        sections = [[69,59,0,7],[64,55,17,6],[56,50,37,5],[52,50,70,2],[60,54,93,0],[53,48,105,0]];
        for(i=[0:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(s=[-1,1]) hull() {
            translate([s*26,-37,38]) scale([9,9,13]) sphere(1);
            translate([s*37,-34,80]) scale([8,10,16]) sphere(1);
        }
    }
}
module head()
{
    color([0.6784, 0.4745, 0.3725])
        head__paint_geom() children();
}

module head__paint_geom() {
    difference() {
        union() {
            sections = [[33,39,0,-36],[52,64,15,-18],[67,78,42,-7],[76,85,81,-3],[79,91,119,0],[78,88,157,4],[73,83,187,6],[59,67,211,7],[37,44,228,7],[10,14,237,7]];
            for(i=[0:len(sections)-2]) hull() {
                for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
            }
            hull() {
                translate([0,-81,143]) scale([13,13,16]) sphere(1);
                translate([0,-104,94]) scale([19,19,12]) sphere(1);
                translate([0,-82,79]) scale([19,14,10]) sphere(1);
            }
            for(s=[-1,1]) {
                translate([s*73,1,104]) rotate([9,0,s*12]) scale([16,21,34]) sphere(1);
                translate([s*30,-75,134]) rotate([0,s*8,0]) scale([31,13,10]) sphere(1);
                translate([s*40,-67,88]) scale([26,15,19]) sphere(1);
                translate([s*13,-83,63]) scale([17,11,6]) sphere(1);
            }
            translate([0,-83,54]) scale([25,10,5]) sphere(1);
        }
        for(s=[-1,1]) {
            translate([s*33,-85,118]) rotate([0,s*4,0]) scale([21,12,8]) sphere(1);
            translate([s*84,-7,109]) scale([9,12,20]) sphere(1);
        }
    }
}
module hair()
{
    color([0.3137, 0.2431, 0.2])
        hair__paint_geom() children();
}

module hair__paint_geom() {
    union() {
        intersection() {
            translate([0,8,157]) scale([83,94,91]) sphere(1,$fs=0.1);
            translate([-95,-110,175]) rotate([-19,0,0]) cube([190,235,150]);
        }
        for(s=[-1,1]) {
            hull() {
                translate([s*38,66,182]) scale([14,21,21]) sphere(1);
                translate([s*41,78,144]) scale([12,14,22]) sphere(1);
                translate([s*35,80,106]) scale([9,13,16]) sphere(1);
            }
            for(i=[0:5]) hull() {
                translate([s*(39+4*cos(i*180)),77,170-i*11]) scale([12,16,10]) sphere(1);
                translate([s*(39-4*cos(i*180)),79,163-i*11]) scale([11,15,9]) sphere(1);
            }
        }
        for(x=[-40,-20,0,20,40]) hull() {
            translate([x,-57,212-abs(x)*0.25]) scale([11,20,8]) sphere(1);
            translate([x*0.85,13,241-abs(x)*0.19]) scale([10,22,7]) sphere(1);
            translate([x*0.9,54,220-abs(x)*0.22]) scale([9,18,8]) sphere(1);
        }
    }
}
module beard()
{
    color([0.2745, 0.2196, 0.1843])
        beard__paint_geom() children();
}

module beard__paint_geom() {
    union() {
        for(s=[-1,1]) {
            hull() {
                translate([s*57,-48,66]) scale([11,12,22]) sphere(1);
                translate([s*36,-69,29]) scale([22,22,22]) sphere(1);
                translate([s*19,-78,9]) scale([22,21,21]) sphere(1);
            }
            hull() {
                translate([s*25,-84,15]) scale([17,16,19]) sphere(1);
                translate([s*20,-88,-17]) scale([12,11,14]) sphere(1);
                translate([s*22,-81,-36]) scale([7,7,9]) sphere(1);
            }
            for(i=[0:2]) hull() {
                translate([s*(29+7*i),-88+5*i,24+9*i]) scale([6,7,12]) sphere(1);
                translate([s*(19+5*i),-95+4*i,4+4*i]) scale([6,6,9]) sphere(1);
            }
        }
    }
}
module left_upper_arm()
{
    color([0.2431, 0.3216, 0.3804])
        left_upper_arm__paint_geom() children();
}

module left_upper_arm__paint_geom() {
    union() {
        sections = [[33,39,-339,0],[49,47,-320,0],[51,50,-300,0],[53,52,-255,-1],[61,59,-182,-3],[72,64,-95,-1],[76,69,-43,0],[65,62,2,0],[44,44,30,0],[15,24,45,0]];
        for(i=[0:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(k=[0:2]) hull() {
            translate([-32+k*7,-44,-244-k*15]) scale([9,9,7]) sphere(1);
            translate([-4+k*6,-49,-259-k*15]) scale([12,8,7]) sphere(1);
        }
    }
}
module left_forearm() {
    sections = [[29,28,-254,-3],[32,31,-244,-3],[38,34,-231,-3],[38,34,-217,-3],[35,33,-205,-2],[42,37,-143,0],[47,42,-97,0],[52,46,-84,0],[52,46,-65,0],[49,45,-59,0],[51,48,-26,1],[47,45,5,0],[32,35,22,0]];
    color([0.3490,0.2667,0.2235]) {
        for(i=[0:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
    }
    color([0.3922,0.4235,0.4431]) {
        for(k=[0:3]) translate([-13,-36-k*2,-205+k*32]) scale([6,7,5]) sphere(1);
    }
}
module left_hand()
{
    color([0.6784, 0.4745, 0.3725])
        left_hand__paint_geom() children();
}

module left_hand__paint_geom() {
    union() {
        hull() {
            translate([0,-3,10]) scale([23,26,17]) sphere(1);
            translate([-3,-2,-44]) scale([22,37,35]) sphere(1);
            translate([-5,2,-80]) scale([17,32,14]) sphere(1);
        }
        for(i=[0:3]) {
            y = -23+i*16;
            len = [143,151,145,128][i];
            hull() {
                translate([-5,y,-72]) scale([13,10,19]) sphere(1);
                translate([-3,y,-108]) scale([10,9,13]) sphere(1);
            }
            hull() {
                translate([-3,y,-107]) scale([10,9,13]) sphere(1);
                translate([6,y,-len+9]) scale([8,8,11]) sphere(1);
            }
        }
        hull() {
            translate([1,-23,-39]) scale([15,16,19]) sphere(1);
            translate([5,-42,-69]) scale([12,12,15]) sphere(1);
            translate([13,-45,-91]) scale([9,10,13]) sphere(1);
        }
    }
}
module right_upper_arm() { mirror([1,0,0]) left_upper_arm(); }
module right_forearm() { mirror([1,0,0]) left_forearm(); }
module right_hand() { mirror([1,0,0]) left_hand(); }
module left_thigh()
{
    color([0.2863, 0.2784, 0.2824])
        left_thigh__paint_geom() children();
}

module left_thigh__paint_geom() {
    union() {
        sections = [[43,43,-451,-7],[53,57,-430,-9],[56,60,-398,-7],[63,62,-354,-3],[72,70,-242,1],[78,80,-137,7],[79,82,-92,9],[72,76,-40,9],[56,65,0,9],[32,43,24,9]];
        for(i=[0:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(k=[0:2]) hull() {
            translate([-36,-48,-336-k*19]) scale([11,8,7]) sphere(1);
            translate([-9,-59,-346-k*19]) scale([14,7,5]) sphere(1);
            translate([13,-53,-359-k*19]) scale([10,8,5]) sphere(1);
        }
        hull() {
            translate([-71,-9,-124]) scale([9,12,16]) sphere(1);
            translate([-69,-17,-192]) scale([8,10,26]) sphere(1);
            translate([-56,-20,-284]) scale([7,9,24]) sphere(1);
        }
    }
}
module left_calf() {
    sections = [[33,38,-397,5],[36,42,-376,5],[35,43,-344,5],[39,46,-307,5],[48,52,-245,6],[57,57,-157,9],[60,60,-107,10],[61,60,-88,7],[59,59,-81,7],[53,53,-76,4],[51,51,-42,0],[49,51,3,-3],[38,44,21,-4]];
    color([0.3137,0.2157,0.1569]) {
        for(i=[0:8]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
        for(k=[0:2]) hull() {
            translate([-20,-31,-309-18*k]) scale([11,9,7]) sphere(1);
            translate([0,-41,-316-18*k]) scale([14,7,5]) sphere(1);
            translate([20,-30,-322-18*k]) scale([9,8,5]) sphere(1);
        }
        hull() {
            translate([-8,66,-124]) scale([6,7,16]) sphere(1);
            translate([-8,58,-207]) scale([5,7,23]) sphere(1);
            translate([-7,48,-300]) scale([5,7,18]) sphere(1);
        }
    }
    color([0.2863,0.2784,0.2824]) {
        for(i=[9:len(sections)-2]) hull() {
            for(j=[i,i+1]) body_slice(sections[j][0],sections[j][1],sections[j][2],sections[j][3]);
        }
    }
}
module boot_outline(scale_factor) {
    scale([scale_factor,scale_factor]) hull() {
        translate([4,-146]) scale([50,51]) circle(1,$fs=0.1);
        translate([-2,-101]) scale([56,53]) circle(1,$fs=0.1);
        translate([0,5]) scale([41,56]) circle(1,$fs=0.1);
    }
}

module left_boot() {
    color([0.1490,0.1373,0.1333]) {
        translate([0,-13,-ankle_z]) {
            linear_extrude(5,scale=1.04) boot_outline(0.96);
            translate([0,0,4]) linear_extrude(10,scale=0.99) boot_outline(0.999);
        }
    }
    color([0.3137,0.2157,0.1569]) {
        translate([0,-13,-ankle_z]) {
            translate([0,0,13]) linear_extrude(9,scale=0.96) boot_outline(0.989);
            hull() {
                translate([0,0,19]) linear_extrude(2) boot_outline(0.94);
                translate([3,-126,39]) scale([45,52,15]) sphere(1);
                translate([0,-52,49]) scale([40,53,24]) sphere(1);
                body_slice(36,41,108,13);
            }
            hull() {
                body_slice(37,43,86,13);
                body_slice(33,38,ankle_z+10,13);
                body_slice(29,34,ankle_z+19,13);
            }
            for(k=[0:2]) hull() {
                translate([-29,-54+k*12,63+k*6]) scale([7,9,6]) sphere(1);
                translate([0,-60+k*12,71+k*6]) scale([12,9,5]) sphere(1);
                translate([28,-49+k*12,63+k*6]) scale([8,9,6]) sphere(1);
            }
        }
    }
}
module right_thigh() { mirror([1,0,0]) left_thigh(); }
module right_calf() { mirror([1,0,0]) left_calf(); }
module right_boot() { mirror([1,0,0]) left_boot(); }
module left_shoulder_plate() {
    color([0.4078,0.4196,0.4118]) {
        hull() {
            translate([-20,0,36]) scale([25,34,17]) sphere(1);
            translate([-50,0,14]) scale([23,53,21]) sphere(1);
            translate([-69,0,-29]) scale([18,48,29]) sphere(1);
            translate([-74,0,-68]) scale([13,36,16]) sphere(1);
            for(s=[-1,1]) translate([-38,s*49,-31]) scale([17,14,24]) sphere(1);
        }
        for(s=[-1,1]) hull() {
            translate([-41,s*49,-44]) scale([6,9,7]) sphere(1);
            translate([-62,s*33,-65]) scale([9,7,6]) sphere(1);
            translate([-78,0,-77]) scale([7,9,6]) sphere(1);
        }
    }
    color([0.5373,0.5647,0.5843]) {
        for(s=[-1,1]) translate([-49,s*48,-17]) scale([8,5,8]) sphere(1);
    }
}
module right_shoulder_plate() { mirror([1,0,0]) left_shoulder_plate(); }
module clasp()
{
    color([0.6, 0.4588, 0.2941])
        clasp__paint_geom() children();
}

module clasp__paint_geom() {
    difference() {
        union() {
            rotate_extrude() polygon([[0,-5],[18,-5],[21,-4],[23,-2],[24,1],[24,4],[22.5,6],[20,6.8],[17,6.8],[15,5.7],[10,6.4],[0,6.8]]);
            translate([0,5,-4]) rotate([180,0,0]) asm_peg(8,10);
        }
        for (i=[0:5]) rotate([0,0,i*60]) hull() {
            translate([5,0,5.5]) cylinder(h=4,r=1.1);
            translate([11,3,5.5]) cylinder(h=4,r=1.35);
            translate([13,5,5.5]) cylinder(h=4,r=0.85);
        }
        translate([0,0,5.2]) cylinder(h=4,r=2.2);
    }
}

// ===== assembly =====
union() {
  translate([0,0,waist_z]) torso();
  translate([0,0,hip_z]) pelvis();
  translate([0,0,neck_base]) neck();
  translate([0,0,head_base]) head();
  translate([0,0,head_base]) hair();
  translate([0,0,head_base]) beard();
  translate([-shoulder_x,0,shoulder_z]) rotate([0,arm_splay,0]) left_upper_arm();
  translate([-shoulder_x-upper_arm_len*sin(arm_splay),0,shoulder_z-upper_arm_len*cos(arm_splay)]) rotate([0,arm_splay,0]) left_forearm();
  translate([-shoulder_x-(upper_arm_len+forearm_len)*sin(arm_splay),-2,shoulder_z-(upper_arm_len+forearm_len)*cos(arm_splay)]) rotate([0,arm_splay,0]) left_hand();
  translate([shoulder_x,0,shoulder_z]) rotate([0,-arm_splay,0]) right_upper_arm();
  translate([shoulder_x+upper_arm_len*sin(arm_splay),0,shoulder_z-upper_arm_len*cos(arm_splay)]) rotate([0,-arm_splay,0]) right_forearm();
  translate([shoulder_x+(upper_arm_len+forearm_len)*sin(arm_splay),-2,shoulder_z-(upper_arm_len+forearm_len)*cos(arm_splay)]) rotate([0,-arm_splay,0]) right_hand();
  translate([-hip_x,0,hip_z]) rotate([0,leg_splay,0]) left_thigh();
  translate([-hip_x-thigh_len*sin(leg_splay),-5,hip_z-thigh_len*cos(leg_splay)]) rotate([0,calf_splay,0]) left_calf();
  translate([-ankle_x,0,ankle_z]) rotate([0,0,-foot_yaw]) left_boot();
  translate([hip_x,0,hip_z]) rotate([0,-leg_splay,0]) right_thigh();
  translate([hip_x+thigh_len*sin(leg_splay),-5,hip_z-thigh_len*cos(leg_splay)]) rotate([0,-calf_splay,0]) right_calf();
  translate([ankle_x,0,ankle_z]) rotate([0,0,foot_yaw]) right_boot();
  translate([-shoulder_x,0,shoulder_z]) rotate([0,arm_splay,0]) left_shoulder_plate();
  translate([shoulder_x,0,shoulder_z]) rotate([0,-arm_splay,0]) right_shoulder_plate();
  translate([46,-98,waist_z+388]) rotate([78,0,8]) clasp();
}
