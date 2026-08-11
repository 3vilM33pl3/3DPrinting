// Catan hex tile tray: a single open hexagonal dish that holds a stack of
// Catan land hexes (~6 tiles at 15mm overall height). No lid, no stacking
// features -- deliberately simple; a taller variant is a tray_h change away.
//
// Tile numbers are for the standard modern base game (45mm side, 79.2mm
// across flats, ~2mm cardboard). Editions vary: print the coupon first and
// caliper every "MEASURE ME" against your tiles before the full tray.
//
// Two thumb scallops on opposite flats (+/-X) expose the stack edge so the
// tiles can be pinched out; the tray has no other openings.
//
// render_mode "tile" is a printable Catan-tile-sized hexagon that press-fits
// the pocket (0.15mm/side vs the tray's loose 0.5mm) -- a false floor or cap.
// render_mode "ring" is the tray wall only, no floor: an open hex hoop the
// tiles slide through (pair it with press-fit "tile" hexes as end caps).
// render_mode "border" is a Catan-tile-sized hex frame (middle removed): it
// contains the landscape area on a tile, keeping the border_w road margin
// along the edges free. Sized like a real tile, so it drops loosely into the
// tray pocket alongside the cardboard tiles.
// render_mode "test" is a quarter-footprint hex tray (pocket 40mm across
// flats -- half the width, a quarter of the area; same height, wall, floor)
// for sand/resin landscape experiments without wasting a full tray. A 5mm
// hole through the floor centre lets a fingertip or dowel push the landscape
// base back out. "test_plate" lays out 4 of them for one print (3MF export);
// "test_tile" is the matching press-fit hex base the landscape is built on.
//
// PRINT: floor down as modelled, no supports. PETG or PLA, 3-4 perimeters.

render_mode = "border";  // "assembly" | "tray" | "coupon" | "tile" | "ring" | "border"
                         // | "test" | "test_plate" | "test_tile"

cyl_fn = 96;
eps = 0.01;

// ---------------------------------------------------------------------------
// Tile + tray parameters
// ---------------------------------------------------------------------------
tile_af = 79;             // tile width across flats            // MEASURE ME
tile_th = 2.0;              // tile thickness (capacity echo)     // MEASURE ME
clr = 0.5;                  // pocket clearance per side (cardboard is fuzzy)

wall = 2.4;                 // 6 perimeters of a 0.4 nozzle
floor_th = 2.0;             // 10 layers at 0.2
tray_h = 15;                // overall outer height
corner_r = 3;               // rounded outer corners
notch_d = 22;               // thumb scallop diameter
notch_floor = 1;            // scallop bottom above the pocket floor

// printable hex the size of a Catan tile, press-fitting the tray pocket
// (use as a false floor under the stack or a cap on top of it)
tile_fit_clr = 0.15;        // per side against the pocket -- snug, not loose
hex_tile_th = 2.0;          // printed hex thickness (10 layers at 0.2)
tile_chamfer = 0.4;         // bottom lead-in chamfer; also eats elephant's foot
border_w = 2;               // "border" frame width = road margin per edge  // MEASURE ME

pocket_af = tile_af + 2 * clr;
pocket_depth = tray_h - floor_th;
capacity = floor(pocket_depth / tile_th);
hex_tile_af = pocket_af - 2 * tile_fit_clr;

// quarter-footprint test tray for landscape material experiments
test_pocket_af = pocket_af / 2;   // half the width = a quarter of the area
test_plate_gap = 8;               // spacing between the 4 plated test trays
test_push_hole_d = 5;             // floor hole to push the tile/landscape out
test_tile_af = test_pocket_af - 2 * tile_fit_clr;  // press-fit landscape base

echo(str("pocket across flats = ", pocket_af, "mm  depth = ", pocket_depth,
         "mm  holds ", capacity, " tiles of ", tile_th, "mm"));
echo(str("printed hex tile across flats = ", hex_tile_af, "mm"));
echo(str("border outer = ", tile_af, "mm  opening across flats = ",
         tile_af - 2 * border_w, "mm"));
echo(str("test tray pocket across flats = ", test_pocket_af,
         "mm  test tile = ", test_tile_af, "mm"));

// ---------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------
// Regular hexagon by across-flats width, rotated so two flats face +/-X
// (where the thumb scallops live).
module hex2d(af) {
    rotate(30) circle(d = af * 2 / sqrt(3), $fn = 6);
}

module thumb_scallops() {
    for (sx = [-1, 1])
        translate([sx * pocket_af / 2, 0, floor_th + notch_floor])
            cylinder(h = tray_h, d = notch_d, $fn = cyl_fn);
}

// Generic hex tray body for a pocket of `paf` across flats: outer body is the
// pocket hex grown by the wall, corners rounded with the offset trick from
// homelab_lib.scad::rounded_box.
module hex_tray(paf) {
    difference() {
        linear_extrude(height = tray_h)
            offset(r = corner_r) offset(delta = wall - corner_r)
                hex2d(paf);
        translate([0, 0, floor_th])
            linear_extrude(height = tray_h)
                hex2d(paf);
    }
}

module tray() {
    difference() {
        hex_tray(pocket_af);
        thumb_scallops();
    }
}

// Quarter-footprint tray for sand/resin landscape tests. No scallops (the
// flats are too short); instead a centre hole through the floor to push the
// press-fit landscape base out from below.
module test_tray() {
    difference() {
        hex_tray(test_pocket_af);
        translate([0, 0, -1])
            cylinder(h = floor_th + 2, d = test_push_hole_d, $fn = cyl_fn);
    }
}

// Press-fit hex base for the test tray: build the landscape on this, push it
// out through the floor hole when done.
module test_tile() {
    chamfered_hex(test_tile_af, hex_tile_th);
}

// 4 test trays in a 2x2 grid for a single print (exported as 3MF).
module test_plate() {
    ext_af = test_pocket_af + 2 * wall;
    pitch_x = ext_af + test_plate_gap;
    pitch_y = ext_af * 2 / sqrt(3) + test_plate_gap;
    for (ix = [-1, 1], iy = [-1, 1])
        translate([ix * pitch_x / 2, iy * pitch_y / 2, 0])
            test_tray();
}

// Tray wall only, no floor: the same hex hoop cut through top to bottom.
module wall_ring() {
    difference() {
        linear_extrude(height = tray_h)
            offset(r = corner_r) offset(delta = wall - corner_r)
                hex2d(pocket_af);
        translate([0, 0, -1])
            linear_extrude(height = tray_h + 2)
                hex2d(pocket_af);
    }
}

// ---------------------------------------------------------------------------
// Printable hexes. chamfered_hex is the shared solid: a flat hex prism with a
// bottom lead-in chamfer; print flat, chamfer down.
// ---------------------------------------------------------------------------
module chamfered_hex(af, th) {
    af0 = af - 2 * tile_chamfer;
    linear_extrude(height = tile_chamfer, scale = af / af0)
        hex2d(af0);
    translate([0, 0, tile_chamfer - eps])
        linear_extrude(height = th - tile_chamfer + eps)
            hex2d(af);
}

// Press-fit hex: sized against the pocket (0.15mm/side) -- false floor or cap.
module hex_tile() {
    chamfered_hex(hex_tile_af, hex_tile_th);
}

// Hex border frame: a Catan-tile-sized hex with its middle cut out. Contains
// the landscape on a tile, leaving border_w free along every edge so the
// roads have room. Tile-sized (not press-fit), so it drops loosely into the
// tray pocket like the cardboard tiles do.
module hex_border() {
    difference() {
        chamfered_hex(tile_af, hex_tile_th);
        translate([0, 0, -1])
            linear_extrude(height = hex_tile_th + 2)
                hex2d(tile_af - 2 * border_w);
    }
}

// ---------------------------------------------------------------------------
// Coupon (fit test): the bottom 5mm of the tray -- full hex opening + floor.
// Drop a real tile in; if it binds, caliper tile_af and reprint.
// ---------------------------------------------------------------------------
module coupon() {
    intersection() {
        tray();
        translate([-100, -100, -1]) cube([200, 200, floor_th + 3 + 1]);
    }
}

// ---------------------------------------------------------------------------
// Assembly preview: tray + ghosted tile stack
// ---------------------------------------------------------------------------
module assembly() {
    tray();
    %color("peru", 0.4)
        for (i = [0 : capacity - 1])
            translate([0, 0, floor_th + i * tile_th + 0.1])
                linear_extrude(height = tile_th - 0.2)
                    hex2d(tile_af);
}

// ---------------------------------------------------------------------------
if (render_mode == "tray")        tray();
else if (render_mode == "coupon") coupon();
else if (render_mode == "tile")   hex_tile();
else if (render_mode == "ring")   wall_ring();
else if (render_mode == "border") hex_border();
else if (render_mode == "test")   test_tray();
else if (render_mode == "test_plate") test_plate();
else if (render_mode == "test_tile")  test_tile();
else                              assembly();
