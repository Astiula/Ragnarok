$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
head_length = 220;
head_depth = 92;
head_height = 106;
handle_length = 169;
handle_bottom = -head_height/2-handle_length+3;
handle_aspect = 0.81;
grip_start = 8;
grip_length = 125;
pommel_bottom = handle_bottom-4;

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

module mj_head_stroke(a,b,w=1.6) {
    hull() {
        translate(a) circle(d=w,$fn=8);
        translate(b) circle(d=w,$fn=8);
    }
}

module mj_head_glyph(i) {
    mj_head_stroke([0,-11],[0,11]);
    if (i==0 || i==3) {
        mj_head_stroke([0,10],[6,5]);
        mj_head_stroke([6,5],[0,0]);
    }
    if (i==1 || i==4) {
        mj_head_stroke([-5,5],[0,10]);
        mj_head_stroke([0,10],[5,5]);
        mj_head_stroke([0,-1],[5,3]);
    }
    if (i==2 || i==4) {
        mj_head_stroke([-5,-5],[5,5]);
        mj_head_stroke([-5,5],[5,-5]);
    }
    if (i==3) mj_head_stroke([0,0],[6,-10]);
    if (i==0) mj_head_stroke([0,1],[-5,6]);
}

module forged_steel_head()
{
    color([0.4118, 0.4431, 0.4706])
        forged_steel_head__paint_geom() children();
}

module forged_steel_head__paint_geom() {
    difference() {
        hull() {
            cube([head_length-24,head_depth-18,head_height],center=true);
            cube([head_length-24,head_depth,head_height-18],center=true);
            cube([head_length,head_depth-28,head_height-28],center=true);
        }
        for (face=[0,180])
            rotate([0,0,face])
                translate([0,-head_depth/2+1.05,0]) rotate([90,0,0])
                    linear_extrude(height=2.2) {
                        for (i=[0:4])
                            translate([(i-2)*23,0]) mj_head_glyph(i);
                        for (s=[-1,1]) {
                            mj_head_stroke([-69,s*24],[69,s*24],1.2);
                            mj_head_stroke([-69,s*24],[-79,s*16],1.2);
                            mj_head_stroke([69,s*24],[79,s*16],1.2);
                        }
                        for (s=[-1,1])
                            translate([s*66,0]) difference() {
                                rotate(45) square(9,center=true);
                                rotate(45) square(6.6,center=true);
                            }
                    }
        for (scar=[[-88,-30,18],[-79,32,-14],[86,28,21],[74,-35,-16]])
            translate([scar[0],-head_depth/2-0.65,scar[1]])
                rotate([0,scar[2],0]) scale([4.5,1.35,0.72]) sphere(1,$fn=10);
    }
}
module wooden_handle()
{
    color([0.5176, 0.3412, 0.2235])
        wooden_handle__paint_geom() children();
}

module wooden_handle__paint_geom() {
    scale([1,handle_aspect,1])
        rotate_extrude($fn=40)
            polygon([[0,0],[12.4,0],[14,2.4],[14.5,19],
                [14,63],[13.2,110],[13.5,135],[15,150],
                [17.6,163],[17.6,167],[16.4,handle_length],[0,handle_length]]);
}
module mj_cap_oct(w,h,c) {
    polygon([[-w/2+c,-h/2],[w/2-c,-h/2],[w/2,-h/2+c],[w/2,h/2-c],
             [w/2-c,h/2],[-w/2+c,h/2],[-w/2,h/2-c],[-w/2,-h/2+c]]);
}

module left_end_cap() {
    color([0.5529,0.3647,0.2078]) {
        rotate([90,0,-90]) translate([0,0,-2]) linear_extrude(height=6)
            difference() {
                mj_cap_oct(head_depth-26,head_height-26,5);
                mj_cap_oct(head_depth-48,head_height-48,5);
            }
    }
    color([0.8275,0.6431,0.2980]) {
        rotate([90,0,-90]) translate([0,0,3.8]) linear_extrude(height=1.2) {
            difference() {
                mj_cap_oct(head_depth-28,head_height-28,5);
                mj_cap_oct(head_depth-31,head_height-31,5);
            }
            for (s=[-1,1]) {
                for (u=[-20,-10,0,10,20])
                    translate([u,s*32]) difference() {
                        rotate(45) square(7,center=true);
                        rotate(45) square(4.5,center=true);
                    }
                for (v=[-20,-10,0,10,20])
                    translate([s*27,v]) difference() {
                        rotate(45) square(6,center=true);
                        rotate(45) square(3.7,center=true);
                    }
            }
        }
    }
}
module right_end_cap() {
    mirror([1,0,0]) left_end_cap();
}
module bronze_neck_collar()
{
    color([0.5529, 0.3647, 0.2078])
        bronze_neck_collar__paint_geom() children();
}

module bronze_neck_collar__paint_geom() {
    scale([1,handle_aspect,1])
        rotate_extrude($fn=48)
            polygon([[14.7,0],[17.6,0],[18.6,0.9],[18.6,2.4],
                     [17.8,3.2],[18.5,8],[20.7,11.3],[21.5,12.2],
                     [21.5,14],[20.6,15.2],[16.4,15.2],[15.4,8]]);
}
module leather_grip()
{
    color([0.2314, 0.1686, 0.1373])
        leather_grip__paint_geom() children();
}

module leather_grip__paint_geom() {
    scale([1,handle_aspect,1])
        difference() {
            multmatrix([[1,0,0,0],[0,1,0,0],[0.20,0.12,1,0],[0,0,0,1]])
                rotate_extrude($fn=40)
                    polygon(concat(
                        [[0,0],[15.4,0],[16.4,2],[16.6,4]],
                        [for (i=[0:8], step=[[0,0],[0.65,-0.75],[1.45,-0.82],[2.5,0],[10,0.23]])
                            [16.4-0.16*i+step[1],6+13*i+step[0]]],
                        [[15.26,122],[14.5,grip_length],[0,grip_length]]
                    ));
            translate([0,0,-6]) cylinder(h=grip_length+12,r=12.4,$fn=40);
        }
}
module bronze_pommel()
{
    color([0.5529, 0.3647, 0.2078])
        bronze_pommel__paint_geom() children();
}

module bronze_pommel__paint_geom() {
    scale([1,handle_aspect,1])
        rotate_extrude($fn=40)
            polygon([[0,0],[12.8,0],[16.4,1.3],[18,2.4],[18.6,3.4],
                     [18.6,4.7],[17.7,5.6],[17.2,9.3],[17.8,10.2],
                     [17.8,11.3],[16.8,12.2],[0,12.2]]);
}
module leather_wrist_loop()
{
    color([0.298, 0.2039, 0.1529])
        leather_wrist_loop__paint_geom() children();
}

module leather_wrist_loop__paint_geom() {
    rotate([90,0,0]) difference() {
        linear_extrude(height=8,center=true)
            offset(r=2,$fn=16) offset(delta=-2)
                polygon([[-8,2.4],[8,2.4],[14,-9],[24,-25],[28,-39],
                         [26,-49],[19,-56],[10,-59],[0,-58],[-9,-53],
                         [-15,-44],[-17,-35],[-16,-26],[-12,-14]]);
        linear_extrude(height=10,center=true)
            offset(r=1.6,$fn=16) offset(delta=-1.6)
                polygon([[-3,-4],[4,-4],[9,-13],[18,-28],[22,-39],
                         [20,-46],[15,-51],[8,-53],[2,-52],[-5,-48],
                         [-10,-41],[-11,-34],[-10,-27],[-7,-16]]);
    }
}

// ===== assembly =====
union() {
  forged_steel_head();
  translate([0,0,handle_bottom]) wooden_handle();
  translate([-head_length/2,0,0]) left_end_cap();
  translate([head_length/2,0,0]) right_end_cap();
  translate([0,0,-head_height/2-13]) bronze_neck_collar();
  translate([0,0,handle_bottom+grip_start]) leather_grip();
  translate([0,0,pommel_bottom]) bronze_pommel();
  translate([0,0,pommel_bottom]) rotate([0,0,-12]) leather_wrist_loop();
}
