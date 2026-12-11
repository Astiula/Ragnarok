$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
hip_z = 935;
hip_half = 101;
waist_z = 1070;
shoulder_x = 165;
shoulder_z = 1437;
neck_z = 1495;
head_z = 1585;
arm_angle = 27;
upper_length = 277;
elbow_x = shoulder_x + upper_length*sin(arm_angle);
elbow_z = shoulder_z - upper_length*cos(arm_angle);
fore_length = 239;
wrist_x = elbow_x + fore_length*sin(arm_angle);
wrist_z = elbow_z - fore_length*cos(arm_angle);
knee_z = 492;
ankle_z = 104;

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

module walk_oval(x,y,z,rx,ry,rz) {
    translate([x,y,z]) scale([rx,ry,rz]) sphere(1,$fn=32);
}

module walk_ring(z,rx,ry,h) {
    translate([0,0,z]) scale([rx,ry,1]) cylinder(r=1,h=h,$fn=48);
}

module pelvis() {
    hull() {
        walk_ring(-74,174,103,7);
        walk_ring(16,190,115,8);
        walk_ring(112,132,90,8);
        walk_ring(143,123,86,8);
    }
    hull() {
        walk_ring(82,154,107,8);
        walk_ring(112,143,102,7);
    }
    for (a=[0:30:330]) rotate([0,0,a]) {
        y = 110 + 70*pow(abs(sin(a)),1.6);
        hull() {
            walk_oval(0,-y,80,31,9,16);
            walk_oval(0,-y-8,-74+10*cos(2*a),28,12,17);
        }
        walk_oval(0,-y-7,71,7,5,7);
    }
    walk_oval(0,-106,99,29,10,19);
    walk_oval(0,-114,99,15,5,10);
}
module torso() {
    hull() {
        walk_ring(-2,118,81,8);
        walk_ring(65,128,87,7);
        walk_ring(169,151,108,7);
        walk_ring(265,172,111,8);
        walk_ring(347,164,92,7);
        walk_ring(414,53,52,10);
    }
    hull() {
        walk_oval(0,-78,91,99,19,27);
        walk_oval(0,-96,252,131,28,66);
        walk_oval(0,-74,342,112,23,24);
    }
    for (s=[-1,1]) {
        hull() {
            walk_oval(s*112,-72,123,14,9,13);
            walk_oval(s*134,-78,257,17,10,13);
            walk_oval(s*126,-66,333,16,10,14);
        }
        for (z=[137,181,225,269,313])
            walk_oval(s*(117+(z-137)/18),-80,z,7,9,6);
    }
    hull() {
        walk_oval(0,-114,258,8,7,20);
        walk_oval(0,-112,210,8,7,14);
    }
}
module neck() {
    hull() {
        walk_ring(-12,48,46,8);
        walk_ring(27,39,39,6);
        walk_ring(85,44,42,6);
        walk_oval(0,0,96,39,37,8);
    }
    for (s=[-1,1]) hull() {
        walk_oval(s*30,-27,9,10,9,14);
        walk_oval(s*20,-34,62,9,8,18);
    }
}
module head() {
    union() {
        difference() {
            hull() {
                walk_oval(0,-29,22,47,51,29);
                walk_oval(0,-5,77,68,76,45);
                walk_oval(0,7,138,76,87,68);
            }
            for (s=[-1,1]) {
                walk_oval(s*32,-72,111,22,15,12);
                walk_oval(s*76,-8,97,5,12,16);
            }
        }
        for (s=[-1,1]) {
            walk_oval(s*32,-65,111,19,10,8);
            hull() {
                walk_oval(s*16,-72,127,7,6,5);
                walk_oval(s*45,-66,129,11,6,4);
            }
            walk_oval(s*69,1,93,13,20,27);
            walk_oval(s*39,-61,86,23,16,19);
            walk_oval(s*10,-83,78,8,10,7);
            walk_oval(s*10,-81,54,13,7,4);
        }
        hull() {
            walk_oval(0,-72,118,11,10,13);
            walk_oval(0,-94,83,10,10,9);
        }
        walk_oval(0,-84,47,22,6,4);
        walk_oval(0,-67,25,30,18,16);
    }
}
module braided_hair() {
    intersection() {
        walk_oval(0,13,142,79,88,73);
        union() {
            translate([-90,-95,151]) cube([180,210,75]);
            translate([-90,16,70]) cube([180,100,98]);
        }
    }
    for (s=[-1,1]) {
        hull() {
            walk_oval(s*62,-33,165,11,15,12);
            walk_oval(s*73,10,153,10,15,13);
            walk_oval(s*52,66,133,16,16,15);
        }
        hull() {
            walk_oval(s*52,63,134,16,17,14);
            walk_oval(s*18,84,66,14,14,16);
        }
        for (i=[0:6])
            translate([s*(49-i*5),74+i*2,131-i*10])
                rotate([0,s*(i%2==0?32:-32),0])
                    walk_oval(0,0,0,13,17,9);
    }
    walk_oval(0,83,63,29,17,13);
}
module brow_point(a,r=6) { walk_oval(75*sin(a),7-85*cos(a),147+9*abs(sin(a)),r,r,6); }

module brow_band() {
    for (a=[-84:12:72]) hull() {
        brow_point(a);
        brow_point(a+12);
    }
    walk_oval(0,-81,148,13,7,10);
    walk_oval(0,-86,149,6,3,6);
}
module left_upper_arm() {
    hull() {
        walk_oval(5,0,-12,56,62,54);
        walk_oval(0,0,-115,49,54,34);
        walk_oval(0,0,-upper_length,34,40,22);
    }
    for (i=[0:2]) hull() {
        walk_oval(-29,-25,-6-i*31,42-i*4,45-i*3,26-i*2);
        walk_oval(-38,22,-12-i*31,34-i*3,36-i*2,24-i*2);
    }
    for (z=[-185,-218,-243]) walk_ring(z,40-(abs(z)-185)/11,44-(abs(z)-185)/14,6);
}
module left_forearm() {
    hull() {
        walk_oval(0,0,-6,32,38,27);
        walk_oval(0,0,-68,37,42,27);
        walk_oval(0,0,-fore_length,22,29,14);
    }
    hull() {
        walk_oval(0,-29,-66,32,17,19);
        walk_oval(0,-20,-216,23,14,17);
    }
    walk_ring(-76,39,44,10);
    walk_ring(-211,27,34,9);
    for (a=[-1,1], z=[-84,-199])
        walk_oval(a*(z>-100?23:16),z>-100?-40:-29,z,6,6,6);
    hull() {
        walk_oval(0,-45,-94,4,4,7);
        walk_oval(0,-34,-194,4,4,7);
    }
}
module left_hand() {
    hull() {
        walk_oval(0,0,2,21,28,15);
        walk_oval(0,0,-36,23,35,27);
        walk_oval(0,0,-76,22,34,24);
    }
    walk_ring(-12,23,30,7);
    for (i=[0:3]) hull() {
        walk_oval(-5,-21+i*14,-77,14,10,20);
        walk_oval(9,-21+i*14,-112+4*abs(i-1),12,9,16);
        walk_oval(17,-21+i*14,-110+4*abs(i-1),10,9,13);
    }
    hull() {
        walk_oval(9,-22,-38,15,14,22);
        walk_oval(22,-34,-72,10,11,14);
        walk_oval(26,-28,-83,9,10,10);
    }
}
module right_upper_arm() { mirror([1,0,0]) left_upper_arm(); }
module right_forearm() { mirror([1,0,0]) left_forearm(); }
module right_hand() { mirror([1,0,0]) left_hand(); }
module left_thigh() {
    hull() {
        walk_oval(0,0,-12,69,65,57);
        walk_oval(-2,4,-128,73,71,72);
        walk_oval(0,1,-275,59,61,63);
        walk_oval(0,-5,knee_z-hip_z,48,50,31);
    }
    for (i=[0:2]) hull() {
        walk_oval(-56+i*3,-28,-183-i*53,11,12,13);
        walk_oval(-48+i*4,-38,-205-i*52,11,10,9);
    }
}
module left_calf() {
    hull() {
        walk_oval(0,-5,0,45,48,30);
        walk_oval(0,9,-91,53,57,51);
        walk_oval(0,2,-226,42,45,59);
        walk_oval(0,0,ankle_z-knee_z,35,39,29);
    }
    hull() {
        walk_oval(0,-44,-1,42,18,37);
        walk_oval(0,-52,-39,33,16,24);
        walk_oval(0,-47,-70,24,15,12);
    }
    translate([0,8,0]) walk_ring(-106,54,60,10);
    walk_ring(-333,40,44,8);
    for (x=[-28,28])
        walk_oval(x,-53,-20,6,6,6);
    hull() {
        walk_oval(0,-58,-31,5,8,12);
        walk_oval(0,-54,-65,4,8,7);
    }
}
module left_foot() {
    hull() {
        translate([0,8,0]) walk_ring(-ankle_z,40,52,16);
        translate([2,-119,0]) walk_ring(-ankle_z,49,65,16);
    }
    hull() {
        walk_oval(0,0,-12,35,39,39);
        walk_oval(0,15,-58,39,43,38);
        walk_oval(1,-76,-63,47,51,32);
        walk_oval(3,-127,-74,46,54,24);
    }
    for (i=[0:2]) hull() {
        walk_oval(-19,-36-i*11,-29-i*7,8,7,5);
        walk_oval(19,-38-i*11,-30-i*7,8,7,5);
    }
}
module right_thigh() { mirror([1,0,0]) left_thigh(); }
module right_calf() { mirror([1,0,0]) left_calf(); }
module right_foot() { mirror([1,0,0]) left_foot(); }

// ===== assembly =====
union() {
  translate([0,0,hip_z]) pelvis();
  translate([0,0,waist_z]) torso();
  translate([0,0,neck_z]) neck();
  translate([0,0,head_z]) head();
  translate([0,0,head_z]) braided_hair();
  translate([0,0,head_z]) brow_band();
  translate([-shoulder_x,0,shoulder_z]) rotate([0,arm_angle,0]) left_upper_arm();
  translate([-elbow_x,0,elbow_z]) rotate([0,arm_angle,0]) left_forearm();
  translate([-wrist_x,0,wrist_z]) rotate([0,arm_angle,0]) left_hand();
  translate([shoulder_x,0,shoulder_z]) rotate([0,-arm_angle,0]) right_upper_arm();
  translate([elbow_x,0,elbow_z]) rotate([0,-arm_angle,0]) right_forearm();
  translate([wrist_x,0,wrist_z]) rotate([0,-arm_angle,0]) right_hand();
  translate([-hip_half,0,hip_z]) left_thigh();
  translate([-hip_half,0,knee_z]) left_calf();
  translate([-hip_half,0,ankle_z]) left_foot();
  translate([hip_half,0,hip_z]) right_thigh();
  translate([hip_half,0,knee_z]) right_calf();
  translate([hip_half,0,ankle_z]) right_foot();
}
