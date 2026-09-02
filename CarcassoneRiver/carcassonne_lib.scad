// Carcassonne "The River" — shared constants and feature modules.
// All relief heights are multiples of the 0.2 mm layer height; all positive
// features are >= 0.8 mm wide (two perimeters of a 0.4 mm nozzle).
// Tile frame is [0,0]..[tile_size,tile_size]; every river/road edge crossing
// is centred on an edge midpoint with a straight perpendicular run-in so any
// two compatible tiles line up.

tile_size   = 45;
tile_h      = 4.0;              // 20 layers, flat bottom
edge_mid    = tile_size / 2;
edge_run    = 5;                // straight run-in from each edge before curving

river_w     = 8.0;              // channel width at grass level
river_depth = 1.2;
river_w_bot = river_w - 2 * river_depth;   // 45 degree banks

road_w      = 3.0;
road_depth  = 0.6;
road_w_bot  = road_w - 2 * road_depth;

city_h      = 0.8;              // plateau above grass
wall_w      = 1.6;              // wall ridge width
wall_h      = 1.6;              // ridge top above grass

pond_depth  = 1.6;              // spring / lake centre depth

chan_fn     = 36;               // cone resolution for channel hulls
$fa = 4; $fs = 0.4;

// ---------------------------------------------------------------------------
// path helpers

// edges: 0 = E, 1 = N, 2 = W, 3 = S
// point d mm inward from the midpoint of an edge (negative d = outside tile)
function edge_pt(e, d) =
    e == 0 ? [tile_size - d, edge_mid] :
    e == 1 ? [edge_mid, tile_size - d] :
    e == 2 ? [d, edge_mid] :
             [edge_mid, d];

function arc_pts(c, r, a0, a1, n = 10) =
    [for (i = [0:n]) c + r * [cos(a0 + (a1 - a0) * i / n),
                              sin(a0 + (a1 - a0) * i / n)]];

function bez_pts(p0, p1, p2, p3, n = 12) =
    [for (i = [0:n])
        let (t = i / n, u = 1 - t)
        u*u*u * p0 + 3*u*u*t * p1 + 3*u*t*t * p2 + t*t*t * p3];

// ---------------------------------------------------------------------------
// tile body

module tile_base() cube([tile_size, tile_size, tile_h]);

// intersect raised features with this so they stop at the tile footprint
module tile_clip() cube([tile_size, tile_size, tile_h + 20]);

// rotate children about the tile centre (used to map N-oriented geometry
// onto any edge, and to place rotated tiles in layouts)
module rot_center(a) {
    translate([edge_mid, edge_mid, 0]) rotate(a)
        translate([-edge_mid, -edge_mid, 0]) children();
}

// ---------------------------------------------------------------------------
// channels (rivers and roads)

// One cross-section of a channel cutter at 2D point p: a truncated cone for
// the sloped banks plus a tall column above it so the cut also passes cleanly
// through raised features (city plateaus/walls -> natural gates).
module chan_shape(p, w_top, w_bot, depth) {
    translate([p.x, p.y, tile_h - depth]) {
        cylinder(d1 = w_bot, d2 = w_top, h = depth, $fn = chan_fn);
        translate([0, 0, depth - 0.01])
            cylinder(d = w_top, h = 20, $fn = chan_fn);
    }
}

// Subtractive channel along a 2D centreline point list. Paths should
// overshoot the tile edges; the subtraction is clipped by the tile body.
module channel_cut(pts, w_top, w_bot, depth) {
    for (i = [0 : len(pts) - 2])
        hull() {
            chan_shape(pts[i],     w_top, w_bot, depth);
            chan_shape(pts[i + 1], w_top, w_bot, depth);
        }
}

module river_cut(pts) channel_cut(pts, river_w, river_w_bot, river_depth);
module road_cut(pts)  channel_cut(pts, road_w,  road_w_bot,  road_depth);

// Spring / lake basin: hull of large cones, 45 degree banks.
// centers = list of 2D points, dtops = matching list of top diameters.
module pond_cut(centers, dtops, depth = pond_depth) {
    hull()
        for (i = [0 : len(centers) - 1])
            translate([centers[i].x, centers[i].y, tile_h - depth])
                cylinder(d1 = dtops[i] - 2 * depth, d2 = dtops[i],
                         h = depth + 0.1, $fn = 48);
}

// ---------------------------------------------------------------------------
// cities

// Half-ellipse city footprint on the N edge, corner to corner, overshooting
// the edge by 2 mm so the open side of the wall ring falls outside the tile
// and is removed by tile_clip(). depth = reach into the tile.
module city_shape2d(depth = 12)
    translate([edge_mid, tile_size])
        scale([1, depth / edge_mid]) circle(r = edge_mid + 2);

// Raised plateau + wall ridge along the city/grass boundary. The ridge ends
// land on the tile corners so adjacent cities' walls meet.
module city_cap(e, depth = 12) {
    rot_center((e - 1) * 90) {
        linear_extrude(tile_h + city_h) city_shape2d(depth);
        linear_extrude(tile_h + wall_h)
            difference() {
                city_shape2d(depth);
                offset(r = -wall_w) city_shape2d(depth);
            }
    }
}

// ---------------------------------------------------------------------------
// buildings and crossings

// Gable-roof prism, footprint len (x) by wid (y) centred at origin, sitting
// on z = 0. Roof pitch is exactly 45 degrees (no supports).
module house(len = 9, wid = 7, wall = 2) {
    translate([-len / 2, 0, 0]) rotate([90, 0, 90]) linear_extrude(len)
        polygon([[-wid/2, 0], [wid/2, 0], [wid/2, wall],
                 [0, wall + wid/2], [-wid/2, wall]]);
}

// Square tower with 45 degree pyramid roof.
module tower(w = 4, h = 5) {
    translate([-w/2, -w/2, 0]) cube([w, w, h]);
    translate([0, 0, h]) linear_extrude(w / 2, scale = 0)
        square(w, center = true);
}

// Cloister: gable chapel with a central tower, placed on the grass at pos.
module cloister(pos, ang = 0) {
    translate([pos.x, pos.y, tile_h]) rotate(ang) {
        house(len = 10, wid = 7);
        tower(w = 4, h = 5.4);
    }
}

// Bridge deck spanning the river channel, deck length along local X.
// Deck top +0.8 above grass, parapet ridges to +1.6; the ~8 mm underside is
// a flat FDM bridge. Union AFTER the channel cuts.
module bridge_deck(pos, ang = 0) {
    deck_w = road_w + 2 * 0.8;
    span   = river_w + 6;
    translate([pos.x, pos.y, 0]) rotate(ang) {
        translate([-span/2, -deck_w/2, tile_h - 0.4])
            cube([span, deck_w, 1.2]);
        for (s = [-1, 1])
            translate([-span/2, s * deck_w/2 - (s > 0 ? 0.8 : 0), tile_h + 0.8])
                cube([span, 0.8, 0.8]);
    }
}

// Ford: shallow causeway across the river at road-floor level, crossing
// direction along local Y. Union AFTER the channel cuts.
module ford(pos, ang = 0) {
    translate([pos.x, pos.y, 0]) rotate(ang)
        translate([-road_w/2, -6, tile_h - river_depth - 0.4])
            cube([road_w, 12, river_depth - road_depth + 0.4]);
}

// Island mound inside a widened river reach: rises back to grass level with
// 45 degree sides. Union AFTER the channel cuts.
module island_mound(p1, p2, d = 8) {
    hull()
        for (p = [p1, p2])
            translate([p.x, p.y, tile_h - river_depth - 0.2])
                cylinder(d1 = d, d2 = d - 2 * (river_depth + 0.2),
                         h = river_depth + 0.2, $fn = chan_fn);
}
