// Carcassonne "The River" — the 10 unique tile designs (12 tiles: straight
// and curve are printed twice). Simplified painted-relief interpretations of
// the tile layouts: recessed water/roads, raised cities and buildings.
//
// Export a single tile:   openscad -o tile.stl -D tile=N river_tiles.scad
// tile = 0 (default) shows all ten in a grid for interactive preview.

include <carcassonne_lib.scad>

// --- 1. Spring: pond in the NW, meandering river exiting S ----------------
module tile_spring() {
    difference() {
        tile_base();
        pond_cut([[11, 34], [16, 30]], [13, 10]);
        river_cut(concat(
            bez_pts([14, 30], [22, 32], [28, 29], [28, 22]),
            bez_pts([28, 22], [28, 15], [22.5, 13], [22.5, 5]),
            [edge_pt(3, -2)]));
    }
}

// --- 2. Straight river W-E with a gentle wiggle (x2) ----------------------
module tile_straight() {
    difference() {
        tile_base();
        river_cut(concat(
            [edge_pt(2, -2)],
            bez_pts([3, 22.5], [15, 28], [30, 17], [42, 22.5], 14),
            [edge_pt(0, -2)]));
    }
}

// --- 3. River curve S-E (x2) ----------------------------------------------
module tile_curve() {
    difference() {
        tile_base();
        river_cut(river_curve_se());
    }
}
function river_curve_se() = concat(
    [edge_pt(3, -2)],
    bez_pts(edge_pt(3, 3), edge_pt(3, 16), edge_pt(0, 16), edge_pt(0, 3)),
    [edge_pt(0, -2)]);

// --- 4. River curve W-S with island + road curve N-E ----------------------
module tile_island_road() {
    path = concat(
        [edge_pt(2, -2)],
        bez_pts(edge_pt(2, 3), edge_pt(2, 16), edge_pt(3, 16), edge_pt(3, 3)),
        [edge_pt(3, -2)]);
    difference() {
        tile_base();
        river_cut(path);
        // widen the mid-reach to hold the island (river-depth basin)
        pond_cut([[13, 17], [19, 12]], [15, 15], river_depth);
        road_cut(concat(
            [edge_pt(1, -2)],
            bez_pts(edge_pt(1, 3), edge_pt(1, 14), edge_pt(0, 14), edge_pt(0, 3)),
            [edge_pt(0, -2)]));
    }
    island_mound([14.5, 15.5], [17, 13.5], 7);
}

// --- 5. City on W, river curve S-E hugging it ------------------------------
module tile_city_curve() {
    difference() {
        union() {
            tile_base();
            intersection() { tile_clip(); city_cap(2, 12); }
        }
        river_cut(river_curve_se());
    }
}

// --- 6. Cloister N of the river, road S over a bridge ----------------------
module tile_cloister() {
    difference() {
        tile_base();
        river_cut(concat(
            [edge_pt(2, -2)],
            bez_pts([3, 22.5], [12, 20], [30, 25], [42, 22.5], 14),
            [edge_pt(0, -2)]));
        road_cut([edge_pt(3, -2), [22.5, 28.5]]);
    }
    bridge_deck([22.5, 22.5], 90);
    cloister([22.5, 32.5]);
}

// --- 7. City N, road from the gate S crossing the river as a ford ----------
module tile_city_road() {
    difference() {
        union() {
            tile_base();
            intersection() { tile_clip(); city_cap(1, 12); }
        }
        river_cut(concat(
            [[-2, 20], [5, 20]],
            bez_pts([5, 20], [17, 22], [28, 18], [40, 20], 14),
            [[47, 20]]));
        road_cut([edge_pt(3, -2), [22.5, 34]]);
    }
    ford([22.5, 19.5]);
}

// --- 8. Cities N and S, river between ---------------------------------------
module tile_city_city() {
    difference() {
        union() {
            tile_base();
            intersection() {
                tile_clip();
                union() { city_cap(1, 9); city_cap(3, 9); }
            }
        }
        river_cut(concat(
            [edge_pt(2, -2)],
            bez_pts([3, 22.5], [15, 24.5], [30, 20.5], [42, 22.5], 14),
            [edge_pt(0, -2)]));
    }
}

// --- 9. Straight river W-E, road N-S over a bridge --------------------------
module tile_bridge() {
    difference() {
        tile_base();
        river_cut([edge_pt(2, -2), edge_pt(0, -2)]);
        road_cut([edge_pt(3, -2), edge_pt(1, -2)]);
    }
    bridge_deck([22.5, 22.5], 90);
}

// --- 10. River W ending in a lake -------------------------------------------
module tile_lake() {
    difference() {
        tile_base();
        river_cut([edge_pt(2, -2), [16, 22.5]]);
        pond_cut([[26, 22.5], [31, 26]], [20, 14]);
    }
}

// ---------------------------------------------------------------------------
// selector: openscad -D tile=N   (0 = preview grid of all ten designs)

tile = 0;

module tile_by_index(n) {
    if      (n == 1)  tile_spring();
    else if (n == 2)  tile_straight();
    else if (n == 3)  tile_curve();
    else if (n == 4)  tile_island_road();
    else if (n == 5)  tile_city_curve();
    else if (n == 6)  tile_cloister();
    else if (n == 7)  tile_city_road();
    else if (n == 8)  tile_city_city();
    else if (n == 9)  tile_bridge();
    else if (n == 10) tile_lake();
}

if (tile == 0) {
    for (n = [1:10])
        translate([((n - 1) % 5) * (tile_size + 5),
                   -floor((n - 1) / 5) * (tile_size + 5), 0])
            tile_by_index(n);
} else {
    tile_by_index(tile);
}
